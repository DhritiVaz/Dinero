import SwiftUI

struct LandingView: View {
    let onGetStarted: () -> Void
    let onSignIn: () -> Void

    @AppStorage("dinero.theme") private var theme = "system"
    @State private var appeared = false

    private var themeIcon: String {
        switch theme {
        case "light": return "sun.max.fill"
        case "dark":  return "moon.fill"
        default:      return "circle.lefthalf.filled"
        }
    }

    private func cycleTheme() {
        switch theme {
        case "system": theme = "light"
        case "light":  theme = "dark"
        default:       theme = "system"
        }
    }

    var body: some View {
        ZStack {
            Color.dinBackground.ignoresSafeArea()

            VStack(spacing: 0) {

                // Top bar — wordmark + theme toggle
                HStack {
                    HStack(spacing: 7) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.appGreen)
                                .frame(width: 28, height: 28)
                            Text("₹")
                                .font(.app(15, weight: .bold))
                                .foregroundColor(.white)
                        }
                        Text("dinero")
                            .font(.app(19, weight: .bold))
                            .tracking(-0.5)
                            .foregroundColor(.dinTextPrimary)
                    }
                    Spacer()
                    Button(action: cycleTheme) {
                        Image(systemName: themeIcon)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.dinTextSecondary)
                            .frame(width: 38, height: 38)
                            .background(Color.dinSurface)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.dinBorder, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Spacer()

                // Headline
                VStack(spacing: 12) {
                    Text("Money,\nminus the mystery.")
                        .font(.app(38, weight: .bold))
                        .tracking(-1.2)
                        .foregroundColor(.dinTextPrimary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(1)

                    Text("Log expenses in plain English, set budgets\nthat keep you honest, and always know\nwhere every rupee went.")
                        .font(.app(14))
                        .foregroundColor(.dinTextSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.horizontal, 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                Spacer(minLength: 28)

                // App preview card — a taste of the dashboard
                previewCard
                    .padding(.horizontal, 34)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .scaleEffect(appeared ? 1 : 0.97)

                Spacer()

                // CTAs
                VStack(spacing: 14) {
                    Button(action: onGetStarted) {
                        HStack {
                            Text("Get Started")
                                .font(.app(15, weight: .semibold))
                                .foregroundColor(.white)
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.75))
                        }
                        .padding(.horizontal, 22)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Color.appGreen)
                        .cornerRadius(14)
                    }

                    HStack(spacing: 4) {
                        Text("Already using Dinero?")
                            .font(.app(13))
                            .foregroundColor(.dinTextMuted)
                        Button(action: onSignIn) {
                            Text("Sign In")
                                .font(.app(13, weight: .semibold))
                                .foregroundColor(.appGreen)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 44)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.55).delay(0.1)) { appeared = true }
        }
    }

    // MARK: - Preview card (static mock of the dashboard)

    private var previewCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LEFT TO SPEND")
                        .font(.app(8, weight: .semibold))
                        .tracking(0.8)
                        .foregroundColor(.dinTextMuted)
                    Text("₹12,450")
                        .font(.app(26, weight: .bold))
                        .tracking(-0.8)
                        .foregroundColor(.appGreen)
                }
                Spacer()
                Image(systemName: "leaf.fill")
                    .font(.system(size: 15))
                    .foregroundColor(.appGreenText)
                    .frame(width: 32, height: 32)
                    .background(Color.appGreenLight)
                    .clipShape(Circle())
            }

            mockBar(icon: "fork.knife",  label: "Food",      progress: 0.45)
            mockBar(icon: "car.fill",    label: "Transport", progress: 0.30)
            mockBar(icon: "bag.fill",    label: "Shopping",  progress: 0.72)
        }
        .padding(16)
        .background(Color.dinSurface)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dinBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.07), radius: 24, y: 10)
    }

    @ViewBuilder
    private func mockBar(icon: String, label: String, progress: CGFloat) -> some View {
        let style = categoryStyle(label)
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(style.text)
                .frame(width: 24, height: 24)
                .background(style.background)
                .clipShape(Circle())

            Text(label)
                .font(.app(11, weight: .medium))
                .foregroundColor(.dinTextSecondary)
                .frame(width: 64, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.dinBorderSub)
                    Capsule()
                        .fill(Color.appGreen)
                        .frame(width: appeared ? geo.size.width * progress : 0)
                        .animation(.easeOut(duration: 0.7).delay(0.45), value: appeared)
                }
            }
            .frame(height: 4)
        }
    }
}
