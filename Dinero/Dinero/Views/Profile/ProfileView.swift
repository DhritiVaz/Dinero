import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthService.self) private var authService
    @Query private var transactions: [Transaction]
    @Query private var accounts: [Account]
    @Query private var profiles: [UserProfile]

    @State private var showAPIKeySheet = false
    @State private var showSignOutAlert = false
    @State private var showAccounts = false
    @AppStorage("dinero.theme") private var theme = "system"

    private var profile: UserProfile? { profiles.first }
    private var displayInitials: String {
        let name = profile?.displayName ?? authService.displayName
        let parts = name.split(separator: " ").prefix(2)
        return parts.map { String($0.prefix(1)) }.joined().uppercased()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Avatar + name
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.appGreen)
                                .frame(width: 64, height: 64)
                            Text(displayInitials.isEmpty ? "D" : displayInitials)
                                .font(.app(22, weight: .bold))
                                .foregroundColor(.white)
                        }
                        Text(profile?.displayName ?? authService.displayName)
                            .font(.app(16, weight: .semibold))
                            .foregroundColor(.dinTextPrimary)
                        Text(profile?.email ?? authService.email)
                            .font(.app(12))
                            .foregroundColor(.dinTextMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)

                    // Mini stats
                    HStack(spacing: 0) {
                        profileStat(value: "\(transactions.count)", label: "Transactions")
                        Rectangle().fill(Color.dinBorder).frame(width: 1, height: 28)
                        profileStat(value: "\(profile?.logStreak ?? 0)", label: "Day streak")
                        Rectangle().fill(Color.dinBorder).frame(width: 1, height: 28)
                        profileStat(value: "\(accounts.count)", label: "Accounts")
                    }
                    .padding(.vertical, 14)
                    .background(Color.dinSurface)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)

                    Divider()

                    // Settings rows
                    VStack(spacing: 0) {
                        // Dark mode
                        HStack {
                            rowIcon("moon.fill")
                            Text("Appearance")
                                .font(.app(13))
                                .foregroundColor(.dinTextPrimary)
                            Spacer()
                            Picker("", selection: $theme) {
                                Text("Light").tag("light")
                                Text("Dark").tag("dark")
                                Text("System").tag("system")
                            }
                            .pickerStyle(.menu)
                            .font(.app(12))
                            .tint(.dinTextSecondary)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        Divider()

                        // Accounts
                        Button { showAccounts = true } label: {
                            HStack {
                                rowIcon("building.columns.fill")
                                Text("Accounts")
                                    .font(.app(13))
                                    .foregroundColor(.dinTextPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.dinTextMuted)
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        Divider()

                        // AI Settings
                        Button { showAPIKeySheet = true } label: {
                            HStack {
                                rowIcon("sparkles")
                                Text("AI Settings")
                                    .font(.app(13))
                                    .foregroundColor(.dinTextPrimary)
                                Spacer()
                                let hasKey = KeychainService.load(key: KeychainService.aiAPIKey) != nil
                                           || KeychainService.load(key: KeychainService.anthropicAPIKey) != nil
                                if hasKey {
                                    Text("Set")
                                        .font(.app(11))
                                        .foregroundColor(.appGreen)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.dinTextMuted)
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        Divider()

                        // Export CSV
                        ShareLink(item: CSVExportService.export(transactions: transactions, accounts: accounts)) {
                            HStack {
                                rowIcon("square.and.arrow.up")
                                Text("Export CSV")
                                    .font(.app(13))
                                    .foregroundColor(.dinTextPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.dinTextMuted)
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                        }
                        Divider()

                        // Sign out
                        Button {
                            showSignOutAlert = true
                        } label: {
                            HStack {
                                rowIcon("rectangle.portrait.and.arrow.right", tint: .appRed)
                                Text("Sign Out")
                                    .font(.app(13))
                                    .foregroundColor(.appRed)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.dinTextMuted)
                            }
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        Divider()
                    }

                    // App version
                    Text("Dinero v1.0")
                        .font(.app(10))
                        .foregroundColor(.dinTextMuted)
                        .padding(.top, 24)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .font(.app(14))
                        .foregroundColor(.appGreen)
                }
            }
        }
        .sheet(isPresented: $showAPIKeySheet) { APIKeySheet() }
        .sheet(isPresented: $showAccounts) { AccountsView() }
        .alert("Sign Out?", isPresented: $showSignOutAlert) {
            Button("Sign Out", role: .destructive) { authService.signOut() }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func profileStat(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.app(17, weight: .semibold))
                .foregroundColor(.dinTextPrimary)
            Text(label)
                .font(.app(10))
                .foregroundColor(.dinTextMuted)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func rowIcon(_ name: String, tint: Color = .appGreen) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(tint.opacity(0.12))
                .frame(width: 34, height: 34)
            Image(systemName: name)
                .font(.system(size: 14))
                .foregroundColor(tint)
        }
        .padding(.trailing, 8)
    }
}

struct APIKeySheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("dinero.ai.provider") private var providerRaw: String = AIProvider.anthropic.rawValue
    @AppStorage("dinero.ai.model")    private var model: String = AIProvider.anthropic.defaultModel

    @State private var apiKey: String = ""
    @State private var saved = false

    private var provider: AIProvider {
        AIProvider(rawValue: providerRaw) ?? .anthropic
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Provider picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PROVIDER")
                            .font(.app(9, weight: .semibold)).tracking(0.8)
                            .foregroundColor(.dinTextMuted)
                        Picker("Provider", selection: $providerRaw) {
                            ForEach(AIProvider.allCases) { p in
                                Text(p.rawValue).tag(p.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: providerRaw) { _, _ in
                            model = provider.defaultModel
                        }
                    }

                    // Model field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MODEL")
                            .font(.app(9, weight: .semibold)).tracking(0.8)
                            .foregroundColor(.dinTextMuted)
                        TextField(provider.defaultModel, text: $model)
                            .font(.app(13))
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                            .padding(12)
                            .background(Color.dinSurface)
                            .cornerRadius(8)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.dinBorder))
                        // Quick-pick chips
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(provider.modelSuggestions, id: \.self) { suggestion in
                                    Button { model = suggestion } label: {
                                        Text(suggestion)
                                            .font(.app(10))
                                            .padding(.horizontal, 8).padding(.vertical, 4)
                                            .background(model == suggestion ? Color.dinTextPrimary : Color.dinSurface)
                                            .foregroundColor(model == suggestion ? .white : .dinTextSecondary)
                                            .cornerRadius(12)
                                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                    }

                    // API key
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API KEY")
                            .font(.app(9, weight: .semibold)).tracking(0.8)
                            .foregroundColor(.dinTextMuted)
                        SecureField(provider.keyPlaceholder, text: $apiKey)
                            .font(.app(13))
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                            .padding(12)
                            .background(Color.dinSurface)
                            .cornerRadius(8)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.dinBorder))
                        Text("Get your key at \(provider.helpURL)")
                            .font(.app(11))
                            .foregroundColor(.dinTextMuted)
                    }

                    if saved {
                        Text("Settings saved")
                            .font(.app(11))
                            .foregroundColor(.appGreen)
                    }

                    Button("Save") {
                        let trimmed = apiKey.trimmingCharacters(in: .whitespaces)
                        if trimmed.isEmpty {
                            KeychainService.delete(key: KeychainService.aiAPIKey)
                        } else {
                            KeychainService.save(key: KeychainService.aiAPIKey, value: trimmed)
                        }
                        saved = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { dismiss() }
                    }
                    .font(.app(13, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color.appGreen)
                    .cornerRadius(10)

                    Spacer()
                }
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle("AI Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.font(.app(14)).foregroundColor(.appGreen)
                }
            }
            .onAppear {
                apiKey = KeychainService.load(key: KeychainService.aiAPIKey)
                     ?? KeychainService.load(key: KeychainService.anthropicAPIKey)
                     ?? ""
                if model.isEmpty { model = provider.defaultModel }
            }
        }
    }
}
