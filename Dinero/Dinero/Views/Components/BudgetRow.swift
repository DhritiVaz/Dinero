import SwiftUI

struct BudgetRow: View {
    let category: String
    let spent: Double
    let limit: Double
    var onTap: () -> Void = {}

    @State private var appeared = false

    private var progress: Double {
        guard limit > 0 else { return 0 }
        return min(spent / limit, 1.0)
    }

    private var statusColor: Color {
        if limit <= 0       { return .dinTextMuted }
        if progress >= 1.0  { return .appRed   }
        if progress >= 0.8  { return .appAmber }
        return .appGreen
    }

    private var statusText: String {
        if limit <= 0 {
            return spent > 0 ? "\(spent.inrFormatted) spent so far" : "Nothing spent yet"
        }
        let remaining = limit - spent
        if remaining < 0  { return "\(abs(remaining).inrFormatted) over budget" }
        if progress >= 0.8 { return "\(remaining.inrFormatted) left — getting close" }
        return "\(remaining.inrFormatted) left"
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 10) {
                HStack(spacing: 11) {
                    let style = categoryStyle(category)
                    Image(systemName: categoryIcon(category))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(style.text)
                        .frame(width: 36, height: 36)
                        .background(style.background)
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(category)
                            .font(.app(14, weight: .medium))
                            .foregroundColor(.dinTextPrimary)
                        Text(statusText)
                            .font(.app(11))
                            .foregroundColor(statusColor)
                    }

                    Spacer(minLength: 8)

                    if limit > 0 {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(spent.inrFormatted)
                                .font(.app(14, weight: .semibold))
                                .foregroundColor(.dinTextPrimary)
                            Text("of \(limit.inrFormatted)")
                                .font(.app(10))
                                .foregroundColor(.dinTextMuted)
                        }
                    } else {
                        Text("Set limit")
                            .font(.app(11, weight: .semibold))
                            .foregroundColor(.appGreenText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.appGreenLight)
                            .clipShape(Capsule())
                    }
                }

                if limit > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.dinBorderSub)
                            Capsule()
                                .fill(statusColor)
                                .frame(width: appeared ? max(geo.size.width * progress, progress > 0 ? 5 : 0) : 0)
                                .animation(.easeOut(duration: 0.5).delay(0.1), value: appeared)
                        }
                    }
                    .frame(height: 5)
                }
            }
            .padding(14)
            .background(Color.dinSurface)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(BudgetCardButtonStyle())
        .onAppear { appeared = true }
    }
}

struct BudgetCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
