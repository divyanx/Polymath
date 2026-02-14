import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Privacy Policy")
                            .font(.largeTitle.bold())
                        Text("Last updated: \(Date().formatted(date: .long, time: .omitted))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    // Overview
                    policySection(
                        title: "Overview",
                        icon: "shield.fill",
                        content: """
                        Polymath - LifeOS is designed to keep your data private. We do not run our own servers, and we do not sell or share your data.
                        """
                    )
                    
                    // Data Collection
                    policySection(
                        title: "Data We Collect",
                        icon: "doc.text.fill",
                        content: """
                        **Your Content:** Tasks, habits, projects, and other data you create in the app.

                        **No Account Required:** The app does not require a separate account or login.

                        **Analytics:** We do not collect analytics, usage data, or behavioral information.
                        """
                    )
                    
                    // Data Storage
                    policySection(
                        title: "Where Your Data Lives",
                        icon: "icloud.fill",
                        content: """
                        **On Your Device:** All your data is stored locally using Apple's SwiftData framework.
                        
                        **In Your iCloud (Optional):** If you enable sync, your data is stored in your personal iCloud account using CloudKit. We do not have access to your iCloud data.
                        
                        **We Do Not Have Servers:** We don't operate backend servers. Your data never touches our infrastructure.
                        """
                    )
                    
                    // Third Parties
                    policySection(
                        title: "Third Parties",
                        icon: "person.2.slash.fill",
                        content: """
                        We do not sell, share, or provide your data to any third parties. Period.
                        
                        The only service involved is Apple's iCloud/CloudKit, governed by Apple's privacy policy.
                        """
                    )
                    
                    // Your Rights
                    policySection(
                        title: "Data Retention and Deletion",
                        icon: "hand.raised.fill",
                        content: """
                        **Export:** You can export all your data at any time from Settings → Data Management.

                        **Delete:** You can delete items directly in the app and clear local data from Settings.

                        **Sync Behavior:** If iCloud sync is enabled, deletions sync across your devices.
                        """
                    )
                    
                    // Calendar Access
                    policySection(
                        title: "Calendar Access",
                        icon: "calendar",
                        content: """
                        If you enable Calendar integration, we request access to your device's calendar to sync tasks. This data is processed locally and, if iCloud sync is enabled, may be synced via your iCloud. We never see your calendar events.
                        """
                    )
                    
                    // Contact
                    policySection(
                        title: "Questions?",
                        icon: "envelope.fill",
                        content: """
                        If you have any questions about this privacy policy or our practices, please contact us at:
                        
                        support@polymathos.app
                        """
                    )
                }
                .padding()
            }
            .navigationTitle("Privacy Policy")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 500)
    }
    
    private func policySection(title: String, icon: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(AppColors.careerAccent)
                Text(title)
                    .font(.headline)
            }
            
            Text(LocalizedStringKey(content))
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    PrivacyPolicyView()
}
