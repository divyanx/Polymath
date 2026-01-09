import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            Form {
                Section("Data") {
                    Text("Skills support has been removed. Settings are simplified.")
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
}
