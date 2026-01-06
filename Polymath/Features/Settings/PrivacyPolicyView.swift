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
                        PolymathOS is designed with your privacy as a top priority. We believe your personal data should remain personal. This policy explains how we handle your information.
                        """
                    )
                    
                    // Data Collection
                    policySection(
                        title: "Data We Collect",
                        icon: "doc.text.fill",
                        content: """
                        **Personal Information:** When you sign in with Apple, we receive your Apple ID, name (if provided), and email (if provided). This is used solely to identify your account for syncing.
                        
                        **Your Content:** Tasks, habits, projects, and other data you create are stored locally on your device and optionally synced to your personal iCloud account.
                        
                        **Analytics:** We do not collect any analytics, usage data, or behavioral information.
                        """
                    )
                    
                    // Data Storage
                    policySection(
                        title: "Where Your Data Lives",
                        icon: "icloud.fill",
                        content: """
                        **On Your Device:** All your data is stored locally using Apple's SwiftData framework.
                        
                        **In Your iCloud:** If you enable sync, your data is stored in your personal iCloud account using CloudKit. We do not have access to your iCloud data.
                        
                        **We Do Not Have Servers:** We don't operate backend servers. Your data never touches our infrastructure.
                        """
                    )
                    
                    // Third Parties
                    policySection(
                        title: "Third Parties",
                        icon: "person.2.slash.fill",
                        content: """
                        We do not sell, share, or provide your data to any third parties. Period.
                        
                        The only third-party service involved is Apple's iCloud/CloudKit for optional sync, which is governed by Apple's privacy policy.
                        """
                    )
                    
                    // Your Rights
                    policySection(
                        title: "Your Rights",
                        icon: "hand.raised.fill",
                        content: """
                        **Export:** You can export all your data at any time from Settings → Data Management.
                        
                        **Delete:** You can delete your account and all associated data from Settings → Account.
                        
                        **Control:** You control whether sync is enabled or disabled.
                        """
                    )
                    
                    // Calendar Access
                    policySection(
                        title: "Calendar Access",
                        icon: "calendar",
                        content: """
                        If you enable Calendar integration, we request access to your device's calendar to sync tasks. This data is processed locally and synced only to your iCloud. We never see your calendar events.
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

