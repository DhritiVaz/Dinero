import SwiftUI

struct AuthView: View {
    @Environment(AuthService.self) private var authService
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack {
            Color.dinBackground.ignoresSafeArea()

            VStack(spacing: 0) {

                // Back to landing
                HStack {
                    if let onBack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.dinTextSecondary)
                                .frame(width: 38, height: 38)
                                .background(Color.dinSurface)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.dinBorder, lineWidth: 1))
                        }
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Spacer()

                // Logo + welcome
                VStack(spacing: 18) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.appGreen)
                            .frame(width: 72, height: 72)
                        Text("₹")
                            .font(.app(34, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .shadow(color: Color.appGreen.opacity(0.3), radius: 18, y: 8)

                    VStack(spacing: 6) {
                        Text("Welcome to Dinero")
                            .font(.app(24, weight: .semibold))
                            .tracking(-0.5)
                            .foregroundColor(.dinTextPrimary)

                        Text("Sign in to start tracking your money.\nYour data stays private and synced.")
                            .font(.app(13))
                            .foregroundColor(.dinTextMuted)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                }

                Spacer()

                // Google Sign-In
                VStack(spacing: 16) {
                    Button {
                        Task { await authService.signInWithGoogle() }
                    } label: {
                        HStack(spacing: 10) {
                            if authService.isLoading {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.dinTextSecondary)
                                    .scaleEffect(0.8)
                            } else {
                                Text("G")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(hex: "#4285F4"))
                                Text("Continue with Google")
                                    .font(.app(14, weight: .semibold))
                                    .foregroundColor(.dinTextPrimary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.dinSurface)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
                    }
                    .disabled(authService.isLoading)

                    if let error = authService.errorMessage {
                        Text(error)
                            .font(.app(11))
                            .foregroundColor(.appRed)
                            .multilineTextAlignment(.center)
                    }

                    Text("By continuing you agree to our Terms of Service")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
            }
        }
    }
}
