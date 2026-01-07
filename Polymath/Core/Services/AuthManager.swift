import SwiftUI
import AuthenticationServices
import CryptoKit
import Combine

// MARK: - Auth Manager
/// Handles Sign in with Apple authentication

@MainActor
final class AuthManager: ObservableObject {
    static let shared = AuthManager()
    
    @Published var isAuthenticated = false
    @Published var userID: String?
    @Published var userName: String?
    @Published var userEmail: String?
    @Published var isLoading = false
    @Published var error: AuthError?
    
    // Persisted state
    @AppStorage("auth_userID") private var storedUserID: String = ""
    @AppStorage("auth_userName") private var storedUserName: String = ""
    @AppStorage("auth_userEmail") private var storedUserEmail: String = ""
    
    enum AuthError: LocalizedError {
        case signInFailed
        case credentialRevoked
        case unknown(Error)
        
        var errorDescription: String? {
            switch self {
            case .signInFailed:
                return "Sign in failed. Please try again."
            case .credentialRevoked:
                return "Your sign in was revoked. Please sign in again."
            case .unknown(let error):
                return error.localizedDescription
            }
        }
    }
    
    private init() {
        // Check stored credentials on init
        if !storedUserID.isEmpty {
            userID = storedUserID
            userName = storedUserName.isEmpty ? nil : storedUserName
            userEmail = storedUserEmail.isEmpty ? nil : storedUserEmail
            isAuthenticated = true
            
            // Verify credential is still valid
            Task {
                await verifyCredentialState()
            }
        }
    }
    
    // MARK: - Sign In with Apple
    
    func handleSignInResult(_ result: Result<ASAuthorization, Error>) {
        isLoading = true
        
        switch result {
        case .success(let authorization):
            handleSuccessfulSignIn(authorization)
        case .failure(let error):
            handleSignInError(error)
        }
        
        isLoading = false
    }
    
    private func handleSuccessfulSignIn(_ authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            error = .signInFailed
            return
        }
        
        // Store user info
        let userID = credential.user
        self.userID = userID
        self.storedUserID = userID
        
        // Name and email are only provided on first sign-in
        if let fullName = credential.fullName {
            let name = [fullName.givenName, fullName.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
            if !name.isEmpty {
                self.userName = name
                self.storedUserName = name
            }
        }
        
        if let email = credential.email {
            self.userEmail = email
            self.storedUserEmail = email
        }
        
        isAuthenticated = true
        error = nil
        
        print("✅ Signed in with Apple: \(userID)")
        
        // Play success haptic
        HapticsManager.shared.play(.success)
    }
    
    private func handleSignInError(_ signInError: Error) {
        if let authError = signInError as? ASAuthorizationError {
            switch authError.code {
            case .canceled:
                // User canceled - don't show error
                print("Sign in canceled by user")
            case .failed, .invalidResponse, .notHandled, .notInteractive:
                error = .signInFailed
            case .unknown:
                error = .unknown(signInError)
            @unknown default:
                error = .unknown(signInError)
            }
        } else {
            error = .unknown(signInError)
        }
    }
    
    // MARK: - Verify Credential State
    
    func verifyCredentialState() async {
        guard let userID = userID else { return }
        
        do {
            let provider = ASAuthorizationAppleIDProvider()
            let state = try await provider.credentialState(forUserID: userID)
            
            await MainActor.run {
                switch state {
                case .authorized:
                    // Credential is valid
                    break
                case .revoked, .notFound:
                    // Credential was revoked or not found - sign out
                    signOut()
                    error = .credentialRevoked
                case .transferred:
                    // User transferred to a different iCloud account
                    signOut()
                @unknown default:
                    break
                }
            }
        } catch {
            print("Failed to verify credential state: \(error)")
        }
    }
    
    // MARK: - Sign Out
    
    func signOut() {
        userID = nil
        userName = nil
        userEmail = nil
        storedUserID = ""
        storedUserName = ""
        storedUserEmail = ""
        isAuthenticated = false
        
        print("👋 Signed out")
    }
    
    // MARK: - Delete Account
    
    func deleteAccount() async -> Bool {
        // Note: Apple doesn't provide an API to delete the Apple ID credential
        // You should delete user data from CloudKit here
        
        // For now, just sign out and clear local data
        signOut()
        
        // Return true to indicate the account deletion was initiated
        // The actual CloudKit data deletion would happen through your backend
        return true
    }
}

// MARK: - Sign In with Apple Button

struct SignInWithAppleButton: View {
    @ObservedObject private var authManager = AuthManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        SignInWithAppleButtonViewRepresentable(
            type: .signIn,
            style: colorScheme == .dark ? .white : .black
        )
        .frame(height: 50)
        .onTapGesture {
            // Handled by the representable
        }
    }
}

// MARK: - View Representable for Sign In with Apple

#if os(iOS)
struct SignInWithAppleButtonViewRepresentable: UIViewRepresentable {
    let type: ASAuthorizationAppleIDButton.ButtonType
    let style: ASAuthorizationAppleIDButton.Style
    
    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: type, style: style)
        button.addTarget(context.coordinator, action: #selector(Coordinator.handleTap), for: .touchUpInside)
        return button
    }
    
    func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
        @objc func handleTap() {
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]
            
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
            Task { @MainActor in
                AuthManager.shared.handleSignInResult(.success(authorization))
            }
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
            Task { @MainActor in
                AuthManager.shared.handleSignInResult(.failure(error))
            }
        }
        
        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = scene.windows.first else {
                fatalError("No window found")
            }
            return window
        }
    }
}
#elseif os(macOS)
struct SignInWithAppleButtonViewRepresentable: NSViewRepresentable {
    let type: ASAuthorizationAppleIDButton.ButtonType
    let style: ASAuthorizationAppleIDButton.Style
    
    func makeNSView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: type, style: style)
        button.target = context.coordinator
        button.action = #selector(Coordinator.handleTap)
        return button
    }
    
    func updateNSView(_ nsView: ASAuthorizationAppleIDButton, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
        @objc func handleTap() {
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]
            
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
            Task { @MainActor in
                AuthManager.shared.handleSignInResult(.success(authorization))
            }
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
            Task { @MainActor in
                AuthManager.shared.handleSignInResult(.failure(error))
            }
        }
        
        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            guard let window = NSApplication.shared.windows.first else {
                fatalError("No window found")
            }
            return window
        }
    }
}
#endif

// MARK: - Auth Settings View

struct AuthSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            // Header
            HStack {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.careerAccent)
                
                Text("Account")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            // Show disabled state when CloudKit is off
            if SyncManager.isCloudKitEnabled {
                signInContent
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
                Text("Sign in is disabled")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Text("Enable CloudKit sync in the app settings to sign in with Apple and sync data across devices.")
                .font(.system(size: 12))
                .foregroundStyle(AppColors.textTertiary)
            
            HStack(spacing: 4) {
                Image(systemName: "iphone")
                    .font(.system(size: 12))
                Text("Your data is stored locally on this device")
                    .font(.system(size: 12))
            }
            .foregroundStyle(AppColors.textTertiary)
        }
    }
    
    private var signInContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sign in to sync your data across all your devices.")
                .font(.system(size: 14))
                .foregroundStyle(AppColors.textSecondary)
            
            SignInWithAppleButtonViewRepresentable(
                type: .signIn,
                style: colorScheme == .dark ? .white : .black
            )
            .frame(height: 44)
            .frame(maxWidth: 280)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            Text("Your data is stored securely in iCloud and synced automatically.")
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textTertiary)
        }
    }
}

// MARK: - Preview

#Preview {
    AuthSettingsView()
        .padding()
}

