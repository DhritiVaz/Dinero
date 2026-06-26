import SwiftUI
import Supabase
import AuthenticationServices

@Observable
class AuthService: NSObject, ASWebAuthenticationPresentationContextProviding {
    var session: Session? = nil
    var isLoading = false
    var errorMessage: String? = nil

    var isAuthenticated: Bool { session != nil }
    var displayName: String   { session?.user.userMetadata["full_name"]?.stringValue ?? "" }
    var email: String         { session?.user.email ?? "" }

    override init() {
        super.init()
        Task { await restoreSession() }
    }

    func restoreSession() async {
        session = supabase.auth.currentSession
    }

    func signInWithGoogle() async {
        isLoading    = true
        errorMessage = nil
        do {
            let url = try supabase.auth.getOAuthSignInURL(
                provider: .google,
                redirectTo: URL(string: "dinero://auth/callback")!
            )
            let callbackURL = try await openWebSession(url: url)
            _ = try await supabase.auth.session(from: callbackURL)
            session = supabase.auth.currentSession
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func handleOAuthCallback(url: URL) async {
        guard url.scheme == "dinero" else { return }
        _ = try? await supabase.auth.session(from: url)
        session = supabase.auth.currentSession
    }

    func signOut() {
        Task {
            try? await supabase.auth.signOut()
            session = nil
        }
    }

    private func openWebSession(url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { cont in
            let webSession = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: "dinero"
            ) { callbackURL, error in
                if let callbackURL { cont.resume(returning: callbackURL) }
                else { cont.resume(throwing: error ?? URLError(.cancelled)) }
            }
            webSession.presentationContextProvider = self
            webSession.prefersEphemeralWebBrowserSession = false
            webSession.start()
        }
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first
            else { return UIWindow(frame: .zero) }
            return scene.keyWindow ?? UIWindow(windowScene: scene)
        }
    }
}
