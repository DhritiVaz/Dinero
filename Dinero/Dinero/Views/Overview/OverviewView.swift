import SwiftUI
import SwiftData
import Charts

struct OverviewView: View {
    var onQuickAdd: () -> Void
    var onSeeAll: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var accounts: [Account]
    @Query private var profiles: [UserProfile]

    @State private var actionTx: Transaction? = nil
    @State private var editingTx: Transaction? = nil
    @State private var deletingTx: Transaction? = nil
    @State private var showDeleteAlert = false

    private var cal: Calendar { Calendar.current }
    private var now: Date { Date() }

    private var startOfMonth: Date {
        cal.date(from: cal.dateComponents([.year, .month], from: now))!
    }

    private var monthTxs: [Transaction] { transactions.filter { $0.date >= startOfMonth } }

    private var totalIncome:   Double { monthTxs.filter { $0.type == "income" }.reduce(0)  { $0 + $1.amount } }
    private var totalExpenses: Double { monthTxs.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount } }
    private var netBalance:    Double { totalIncome - totalExpenses }

    private var greeting: String {
        switch cal.component(.hour, from: now) {
        case 5..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default:      return "Hello"
        }
    }

    private var firstName: String {
        let name = profiles.first?.displayName ?? ""
        return name.split(separator: " ").first.map(String.init) ?? ""
    }

    private var coloredCategories: [(category: String, total: Double, color: Color)] {
        let expenses = monthTxs.filter { $0.type == "expense" }
        let totals = Dictionary(grouping: expenses, by: { $0.category })
            .mapValues { $0.reduce(0.0) { $0 + $1.amount } }
            .sorted { $0.value > $1.value }
            .prefix(5)
        return totals.map { (category: $0.key, total: $0.value, color: categoryStyle($0.key).text) }
    }

    private var recentTransactions: [Transaction] {
        Array(transactions.prefix(5))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {

                // Header — greeting + date
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(firstName.isEmpty ? greeting : "\(greeting), \(firstName)")
                            .font(.app(22, weight: .semibold))
                            .tracking(-0.6)
                            .foregroundColor(.dinTextPrimary)
                        Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .font(.app(11))
                            .foregroundColor(.dinTextMuted)
                    }
                    Spacer()
                    if let profile = profiles.first, profile.logStreak > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                                .foregroundColor(Color(hex: "#E05A1A"))
                            Text("\(profile.logStreak) days")
                                .font(.app(11, weight: .medium))
                                .foregroundColor(.dinTextSecondary)
                        }
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(Color.dinSurface)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.dinBorder, lineWidth: 1))
                    }
                }
                .padding(.bottom, 2)

                // HERO — net balance + income/expense stats
                AppCard {
                    VStack(spacing: 14) {
                        VStack(spacing: 4) {
                            Text("NET BALANCE")
                                .font(.app(9, weight: .semibold))
                                .tracking(1.0)
                                .foregroundColor(.dinTextMuted)

                            Text((netBalance >= 0 ? "+" : "−") + abs(netBalance).inrFormatted)
                                .font(.app(44, weight: .bold))
                                .tracking(-1.6)
                                .foregroundColor(netBalance >= 0 ? .appGreen : .appRed)
                                .contentTransition(.numericText())
                                .minimumScaleFactor(0.55)
                                .lineLimit(1)

                            Text(netBalance >= 0 ? "surplus this month" : "deficit this month")
                                .font(.app(12))
                                .foregroundColor(.dinTextMuted)
                        }
                        .frame(maxWidth: .infinity)

                        HStack(spacing: 10) {
                            statPill(
                                icon: "arrow.down.left",
                                label: "INCOME",
                                amount: totalIncome,
                                tint: .appGreenText,
                                background: .appGreenLight
                            )
                            statPill(
                                icon: "arrow.up.right",
                                label: "EXPENSES",
                                amount: totalExpenses,
                                tint: .appRed,
                                background: .appRedLight
                            )
                        }
                    }
                }

                // QUICK ADD — looks like an input, opens the quick add popup
                Button(action: onQuickAdd) {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.appGreen)
                        Text("Add expense — try \u{201C}coffee 60\u{201D}")
                            .font(.app(13))
                            .foregroundColor(.dinTextMuted)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Color.dinSurface)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(BudgetCardButtonStyle())

                // SPENDING DONUT
                if !coloredCategories.isEmpty {
                    AppCard {
                        HStack(spacing: 16) {
                            Chart(coloredCategories, id: \.category) { item in
                                SectorMark(
                                    angle: .value("Amount", item.total),
                                    innerRadius: .ratio(0.6),
                                    angularInset: 2
                                )
                                .foregroundStyle(item.color)
                                .cornerRadius(2)
                            }
                            .frame(width: 76, height: 76)

                            VStack(alignment: .leading, spacing: 0) {
                                Text("TOP SPENDING")
                                    .font(.app(9, weight: .semibold))
                                    .tracking(0.8)
                                    .foregroundColor(.dinTextMuted)
                                    .padding(.bottom, 7)
                                ForEach(coloredCategories, id: \.category) { item in
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(item.color)
                                            .frame(width: 6, height: 6)
                                        Text(item.category)
                                            .font(.app(11))
                                            .foregroundColor(.dinTextSecondary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(item.total.inrCompact)
                                            .font(.app(11, weight: .semibold))
                                            .foregroundColor(.dinTextPrimary)
                                    }
                                    .padding(.vertical, 3)
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }

                // RECENT ACTIVITY
                HStack {
                    Text("RECENT ACTIVITY")
                        .font(.app(9, weight: .semibold))
                        .tracking(1.0)
                        .foregroundColor(.dinTextMuted)
                    Spacer()
                    if !recentTransactions.isEmpty {
                        Button(action: onSeeAll) {
                            Text("See all")
                                .font(.app(11, weight: .semibold))
                                .foregroundColor(.appGreen)
                        }
                    }
                }
                .padding(.top, 6)

                if recentTransactions.isEmpty {
                    AppCard {
                        VStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 22))
                                .foregroundColor(.appGreenText)
                                .frame(width: 44, height: 44)
                                .background(Color.appGreenLight)
                                .clipShape(Circle())
                            Text("Nothing here yet")
                                .font(.app(14, weight: .semibold))
                                .foregroundColor(.dinTextPrimary)
                            Text("Add your first expense above —\njust type something like \u{201C}lunch 80\u{201D}.")
                                .font(.app(12))
                                .foregroundColor(.dinTextMuted)
                                .multilineTextAlignment(.center)
                                .lineSpacing(2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                } else {
                    ForEach(recentTransactions) { tx in
                        Button { actionTx = tx } label: {
                            TransactionRow(transaction: tx)
                        }
                        .buttonStyle(BudgetCardButtonStyle())
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.dinBackground)
        .confirmationDialog(
            actionTx?.name ?? "",
            isPresented: Binding(get: { actionTx != nil }, set: { if !$0 { actionTx = nil } }),
            titleVisibility: .visible
        ) {
            Button("Edit") { editingTx = actionTx; actionTx = nil }
            Button("Delete", role: .destructive) { deletingTx = actionTx; actionTx = nil; showDeleteAlert = true }
            Button("Cancel", role: .cancel) { actionTx = nil }
        }
        .sheet(item: $editingTx) { tx in
            AddTransactionSheet(editingTransaction: tx)
        }
        .alert("Delete Transaction?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let tx = deletingTx {
                    modelContext.delete(tx)
                    try? modelContext.save()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    @ViewBuilder
    private func statPill(icon: String, label: String, amount: Double, tint: Color, background: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(tint)
                .frame(width: 26, height: 26)
                .background(background)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.app(8, weight: .semibold))
                    .tracking(0.8)
                    .foregroundColor(.dinTextMuted)
                Text(amount.inrFormatted)
                    .font(.app(15, weight: .semibold))
                    .foregroundColor(.dinTextPrimary)
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Color.dinBorderSub.opacity(0.5))
        .cornerRadius(10)
    }
}
