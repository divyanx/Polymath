import SwiftUI
import CloudKit
import Combine

// MARK: - Sync Manager
/// Monitors CloudKit sync status and handles sync-related operations

@MainActor
final class SyncManager: ObservableObject {
    static let shared = SyncManager()
    
    // CloudKit on for release (iCloud-only sync). Keep debug off to avoid simulator lag:
    // Target → Signing & Capabilities → + iCloud → Check CloudKit → Add Container
    static let isCloudKitEnabled: Bool = {
        #if targetEnvironment(simulator)
        return false
        #else
        #if DEBUG
        return true
        #else
        return true
        #endif
        #endif
    }()
    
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
    
    @Published private(set) var isCheckingStatus = false
    private var cancellables = Set<AnyCancellable>()
    private var hasStartedChecking = false
    
    private init() {
        // Don't do any CloudKit operations in init - they block!
        // Status will be checked lazily when the view appears
        syncStatus = .unknown
    }
    
    // MARK: - Check Account Status (call from view's onAppear)
    
    func checkAccountStatusIfNeeded() {
        // Skip if CloudKit is disabled
        guard Self.isCloudKitEnabled else {
            syncStatus = .unavailable
            isCheckingStatus = false
            return
        }
        
        // Only check once per app session
        guard !hasStartedChecking else { return }
        hasStartedChecking = true
        isCheckingStatus = true
        
        // Run on background thread to avoid blocking UI
        Task.detached(priority: .utility) {
            do {
                // This will throw if CloudKit entitlements are not configured
                let container = CKContainer.default()
                let status = try await container.accountStatus()
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.isCheckingStatus = false
                    
                    switch status {
                    case .available:
                        self.syncStatus = .available
                        self.error = nil
                        // Start observing changes only after successful check
                        self.observeAccountChanges()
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
                }
            } catch {
                // CloudKit not configured or other error - show as unavailable
                await MainActor.run { [weak self] in
                    self?.isCheckingStatus = false
                    self?.syncStatus = .unavailable
                    self?.error = .unknown(error)
                }
            }
        }
    }
    
    // MARK: - Observe Account Changes
    
    private func observeAccountChanges() {
        NotificationCenter.default.publisher(for: .CKAccountChanged)
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main) // Debounce rapid changes
            .sink { [weak self] _ in
                // Reset and recheck
                self?.hasStartedChecking = false
                self?.checkAccountStatusIfNeeded()
            }
            .store(in: &cancellables)
    }
    
    // Force refresh (for pull-to-refresh or manual retry)
    func forceRefresh() {
        hasStartedChecking = false
        syncStatus = .unknown
        checkAccountStatusIfNeeded()
    }
    
    // MARK: - Trigger Manual Sync

    func triggerSync() async {
        guard Self.isCloudKitEnabled else {
            syncStatus = .unavailable
            return
        }

        isSyncing = true
        defer { isSyncing = false }

        do {
            let status = try await CKContainer.default().accountStatus()
            switch status {
            case .available:
                syncStatus = .available
                lastSyncDate = Date() // Record sync time only when account is confirmed available
                error = nil
            case .noAccount:
                syncStatus = .noAccount
                error = .noAccount
            case .restricted:
                syncStatus = .restricted
                error = nil
            case .couldNotDetermine, .temporarilyUnavailable:
                syncStatus = .unavailable
            @unknown default:
                syncStatus = .unknown
            }
        } catch {
            syncStatus = .unavailable
            self.error = .unknown(error)
        }
    }
}

// MARK: - Sync Status View

struct SyncStatusView: View {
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
                        .fill(SyncManager.isCloudKitEnabled ? Color.green : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(SyncManager.isCloudKitEnabled ? "Enabled" : "Disabled")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            // Content
            if SyncManager.isCloudKitEnabled {
                enabledContent
            } else {
                disabledContent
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
    
    private var disabledContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "info.circle")
                    .foregroundStyle(.orange)
                Text("iCloud sync is disabled")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Text("Your data is stored locally on this device only.")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textTertiary)
        }
    }
    
    private var enabledContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppColors.success)
                Text("Your data syncs automatically across devices")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    VStack {
        SyncStatusView()
    }
    .padding()
}
