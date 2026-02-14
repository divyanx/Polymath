import SwiftUI

// MARK: - Page Indicator
// Shows dots for 4 pages, auto-fades after 1 second

struct PageIndicator: View {
    @Binding var selectedTab: Int
    @State private var isVisible = true
    @State private var fadeTimer: Timer?

    let totalPages: Int = 4

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<totalPages, id: \.self) { index in
                Image(systemName: index == selectedTab ? "circle.fill" : "circle")
                    .font(.system(size: 6))
                    .foregroundStyle(index == selectedTab ? .white : .white.opacity(0.4))
            }
        }
        .opacity(isVisible ? 1 : 0)
        .animation(.easeOut(duration: 0.3), value: isVisible)
        .onChange(of: selectedTab) { _, _ in
            // Show indicator when page changes
            showIndicator()
        }
        .onAppear {
            // Show initially, then fade after 1 second
            showIndicator()
        }
    }

    private func showIndicator() {
        isVisible = true
        fadeTimer?.invalidate()
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { _ in
            withAnimation(.easeOut(duration: 0.3)) {
                isVisible = false
            }
        }
    }
}
