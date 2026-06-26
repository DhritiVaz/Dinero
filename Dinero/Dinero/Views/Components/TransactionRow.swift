import SwiftUI

struct TransactionRow: View {
    let transaction: Transaction

    private var dateLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(transaction.date)     { return "Today" }
        if cal.isDateInYesterday(transaction.date) { return "Yesterday" }
        return transaction.date.formatted(.dateTime.day().month(.abbreviated))
    }

    var body: some View {
        let style = categoryStyle(transaction.category)
        HStack(spacing: 11) {
            Image(systemName: categoryIcon(transaction.category))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(style.text)
                .frame(width: 36, height: 36)
                .background(style.background)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(transaction.name)
                        .font(.app(13, weight: .medium))
                        .foregroundColor(.dinTextPrimary)
                        .lineLimit(1)
                    if transaction.isRecurring {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 9))
                            .foregroundColor(.dinTextMuted)
                    }
                }
                Text("\(transaction.category) · \(dateLabel)")
                    .font(.app(11))
                    .foregroundColor(.dinTextMuted)
            }

            Spacer(minLength: 8)

            Text((transaction.type == "income" ? "+" : "−") + transaction.amount.inrFormatted)
                .font(.app(14, weight: .semibold))
                .foregroundColor(transaction.type == "income" ? .appGreen : .dinTextPrimary)
        }
        .padding(12)
        .background(Color.dinSurface)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
}
