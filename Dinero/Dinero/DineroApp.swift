import SwiftUI
import SwiftData
import UIKit

@main
struct DineroApp: App {
    @State private var authService = AuthService()
    @AppStorage("dinero.theme") private var theme = "system"

    init() {
        // Disable rubber-band only on the UIPageViewController's scroll view.
        // Scoping with whenContainedInInstancesOf prevents this from applying
        // to the keyboard's internal UIScrollViews, which caused glitches.
        UIScrollView.appearance(whenContainedInInstancesOf: [UIPageViewController.self]).bounces = false
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Transaction.self,
            Account.self,
            Budget.self,
            UserProfile.self,
            ChatMessage.self,
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(authService)
                .preferredColorScheme(colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }

    private var colorScheme: ColorScheme? {
        switch theme {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }
}

struct RootView: View {
    @Environment(AuthService.self) private var authService
    @State private var showAuth = false

    var body: some View {
        Group {
            if authService.isAuthenticated {
                MainTabView()
            } else if showAuth {
                AuthView(onBack: { showAuth = false })
            } else {
                LandingView(
                    onGetStarted: { showAuth = true },
                    onSignIn:     { showAuth = true }
                )
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authService.isAuthenticated)
        .animation(.easeInOut(duration: 0.25), value: showAuth)
        .onChange(of: authService.isAuthenticated) { _, isAuth in
            if !isAuth { showAuth = false }
        }
        .onOpenURL { url in
            Task { await authService.handleOAuthCallback(url: url) }
        }
    }
}
