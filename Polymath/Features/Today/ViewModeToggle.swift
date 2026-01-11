import SwiftUI

struct ViewModeToggle: View {
    @Binding var showWeekly: Bool
    var onChange: ((Bool) -> Void)? = nil
    
    private var selectedColor: Color { AppColors.careerAccent }
    
    var body: some View {
        HStack(spacing: 0) {
            toggleChip(title: "Daily", isSelected: !showWeekly) {
                setWeekly(false)
            }
            toggleChip(title: "Weekly", isSelected: showWeekly) {
                setWeekly(true)
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(AppColors.surface.opacity(0.22))
        )
        .overlay(
            Capsule()
                .stroke(selectedColor.opacity(0.18), lineWidth: 1)
        )
    }
    
    private func toggleChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : AppColors.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? selectedColor : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }
    
    private func setWeekly(_ value: Bool) {
        guard value != showWeekly else { return }
        withAnimation(.spring(response: 0.25)) {
            showWeekly = value
        }
        onChange?(value)
    }
}

