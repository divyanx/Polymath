import SwiftUI
import CloudKit
import Combine

// MARK: - Sync Manager
/// Monitors CloudKit sync status and handles sync-related operations

@MainActor
final class SyncManager: ObservableObject {
    static let shared = SyncManager()
    
    @Published var syncStatus: SyncStatus = .unknown
    @Published var lastSyncDate: Date?
    @Published var isSyncing = false
    @Published var error: SyncError?
    
    enum SyncStatus {
        case unknown
        case available
        case unavailable
        case restricted
        case noAccount
        
        var description: String {
            switch self {
            case .unknown: return "Checking..."
            case .available: return "Syncing"
            case .unavailable: return "Unavailable"
            case .restricted: return "Restricted"
            case .noAccount: return "No iCloud Account"
            }
        }
        
        var icon: String {
            switch self {
            case .unknown: return "icloud.slash"
            case .available: return "icloud.fill"
            case .unavailable: return "icloud.slash"
            case .restricted: return "exclamationmark.icloud"
            case .noAccount: return "person.icloud.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .unknown: return .gray
            case .available: return .green
            case .unavailable, .restricted, .noAccount: return .orange
            }
        }
    }
    
    enum SyncError: LocalizedError {
        case noAccount
        case networkUnavailable
        case quotaExceeded
        case unknown(Error)
        
        var errorDescription: String? {
            switch self {
            case .noAccount:
                return "Please sign in to iCloud in Settings."
            case .networkUnavailable:
                return "Network connection unavailable."
            case .quotaExceeded:
                return "iCloud storage is full."
            case .unknown(let error):
                return error.localizedDescription
            }
        }
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        checkAccountStatus()
        observeAccountChanges()
    }
    
    // MARK: - Check Account Status
    
    func checkAccountStatus() {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            
            do {
                let status = try await CKContainer.default().accountStatus()
                
                switch status {
                case .available:
                    self.syncStatus = .available
                    self.error = nil
                case .noAccount:
                    self.syncStatus = .noAccount
                    self.error = .noAccount
                case .restricted:
                    self.syncStatus = .restricted
                case .couldNotDetermine:
                    self.syncStatus = .unknown
                case .temporarilyUnavailable:
                    self.syncStatus = .unavailable
                @unknown default:
                    self.syncStatus = .unknown
                }
            } catch {
                print("CloudKit account status error: \(error)")
            }
        }
    }
    
    // MARK: - Observe Account Changes
    
    private func observeAccountChanges() {
        NotificationCenter.default.publisher(for: .CKAccountChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.checkAccountStatus()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Trigger Manual Sync
    
    func triggerSync() async {
        isSyncing = true
        
        // SwiftData handles sync automatically with CloudKit
        // This is mainly for UI feedback
        try? await Task.sleep(for: .seconds(1))
        
        lastSyncDate = Date()
        isSyncing = false
    }
}

// MARK: - Sync Status View

struct SyncStatusView: View {
    @ObservedObject private var syncManager = SyncManager.shared
    @ObservedObject private var authManager = AuthManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            // Header
            HStack {
                Image(systemName: "icloud.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.careerAccent)
                
                Text("iCloud Sync")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                // Status indicator
                HStack(spacing: 6) {
                    Circle()
                        .fill(syncManager.syncStatus.color)
                        .frame(width: 8, height: 8)
                    
                    Text(syncManager.syncStatus.description)
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            // Content based on auth state
            if authManager.isAuthenticated {
                syncEnabledView
            } else {
                signInRequiredView
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? Color.white.opacity(0.05) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05), lineWidth: 1)
        )
    }
    
    private var syncEnabledView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppColors.success)
                Text("Your data syncs automatically across all devices")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            if let lastSync = syncManager.lastSyncDate {
                Text("Last synced: \(lastSync.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            Button {
                Task {
                    await syncManager.triggerSync()
                }
            } label: {
                HStack {
                    if syncManager.isSyncing {
                        ProgressView()
                            .scaleEffect(0.7)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    Text("Sync Now")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.careerAccent)
            }
            .buttonStyle(.plain)
            .disabled(syncManager.isSyncing)
            
            if let error = syncManager.error {
                Text(error.localizedDescription)
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
            }
        }
    }
    
    private var signInRequiredView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("Sign in required for sync")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Text("Sign in with Apple to sync your data across all your devices.")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textTertiary)
        }
    }
}

// MARK: - Preview

#Preview {
    VStack {
        SyncStatusView()
        AuthSettingsView()
    }
    .padding()
}

