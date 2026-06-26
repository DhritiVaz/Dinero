import SwiftUI

struct StatCard: View {
    let label: String
    let amount: Double
    let subtitle: String
    let amountColor: Color

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 6) {
                Text(label.uppercased())
                    .font(.app(9, weight: .semibold))
                    .tracking(0.8)
                    .foregroundColor(.dinTextMuted)

                Text(amount.inrFormatted)
                    .font(.app(22, weight: .semibold))
                    .tracking(-0.6)
                    .foregroundColor(amountColor)
                    .contentTransition(.numericText())

                Text(subtitle)
                    .font(.app(11))
                    .foregroundColor(.dinTextMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
