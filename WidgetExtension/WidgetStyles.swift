#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

struct WidgetPalette {
    let backgroundTop: Color
    let backgroundBottom: Color
    let ink: Color
    let mist: Color
    let accentA: Color
    let accentB: Color
    let accentC: Color
    let cardFill: Color
    let cardStroke: Color

    init(colorScheme: ColorScheme) {
        if colorScheme == .dark {
            backgroundTop = Color(red: 0.12, green: 0.13, blue: 0.16)
            backgroundBottom = Color(red: 0.08, green: 0.09, blue: 0.12)
            ink = Color(red: 0.95, green: 0.95, blue: 0.96)
            mist = Color(red: 0.70, green: 0.72, blue: 0.76)
            accentA = Color(red: 0.32, green: 0.78, blue: 0.70)
            accentB = Color(red: 0.94, green: 0.68, blue: 0.30)
            accentC = Color(red: 0.90, green: 0.45, blue: 0.38)
            cardFill = Color(red: 0.16, green: 0.17, blue: 0.20).opacity(0.85)
            cardStroke = Color.white.opacity(0.08)
        } else {
            backgroundTop = Color(red: 0.98, green: 0.97, blue: 0.95)
            backgroundBottom = Color(red: 0.92, green: 0.95, blue: 0.96)
            ink = Color(red: 0.12, green: 0.13, blue: 0.16)
            mist = Color(red: 0.45, green: 0.50, blue: 0.55)
            accentA = Color(red: 0.18, green: 0.63, blue: 0.56)
            accentB = Color(red: 0.90, green: 0.62, blue: 0.24)
            accentC = Color(red: 0.82, green: 0.35, blue: 0.30)
            cardFill = Color.white.opacity(0.78)
            cardStroke = Color.black.opacity(0.08)
        }
    }
}

struct WidgetBackground: View {
    let palette: WidgetPalette

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [palette.backgroundTop, palette.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(palette.accentA.opacity(0.18))
                .blur(radius: 22)
                .offset(x: -70, y: -60)

            Circle()
                .fill(palette.accentB.opacity(0.20))
                .blur(radius: 26)
                .offset(x: 85, y: 75)
        }
    }
}

struct WidgetChrome<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let palette = WidgetPalette(colorScheme: colorScheme)
        if #available(iOS 17.0, macOS 14.0, *) {
            content
                .containerBackground(for: .widget) {
                    WidgetBackground(palette: palette)
                }
        } else {
            content
                .background(WidgetBackground(palette: palette))
        }
    }
}

struct WidgetRing: View {
    let progress: Double
    let tint: Color
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress.clamped01)
                .stroke(
                    tint,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

extension Double {
    var clamped01: Double {
        min(max(self, 0), 1)
    }
}

extension WidgetSummary {
    var habitProgress: Double {
        guard activeHabits > 0 else { return 0 }
        return Double(habitsCompletedToday) / Double(activeHabits)
    }

    var dueTotal: Int {
        tasksDueToday + tasksOverdue
    }

    var momentumScore: Int {
        let total = max(1, dueTotal)
        let overduePenalty = Double(tasksOverdue) / Double(total)
        let score = (habitProgress * 0.7) + ((1 - overduePenalty) * 0.3)
        return Int((score.clamped01 * 100).rounded())
    }
}
#endif
