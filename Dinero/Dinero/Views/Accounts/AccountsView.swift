import SwiftUI
import SwiftData

struct AccountsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var accounts: [Account]
    @Query private var transactions: [Transaction]

    @State private var newName: String = ""
    @State private var newBalance: String = ""
    @State private var deletingAccount: Account? = nil
    @State private var showDeleteAlert = false

    private var totalBalance: Double {
        accounts.reduce(0.0) { $0 + $1.currentBalance(transactions: transactions) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {

                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Accounts")
                            .font(.app(22, weight: .semibold))
                            .tracking(-0.6)
                            .foregroundColor(.dinTextPrimary)
                        Text("\(accounts.count) account\(accounts.count == 1 ? "" : "s")")
                            .font(.app(11))
                            .foregroundColor(.dinTextMuted)
                    }
                    Spacer()
                }

                // Hero — total balance
                AppCard {
                    VStack(spacing: 3) {
                        Text("TOTAL BALANCE")
                            .font(.app(9, weight: .semibold))
                            .tracking(1.0)
                            .foregroundColor(.dinTextMuted)

                        Text(totalBalance.inrFormatted)
                            .font(.app(40, weight: .bold))
                            .tracking(-1.4)
                            .foregroundColor(totalBalance >= 0 ? .appGreen : .appRed)
                            .contentTransition(.numericText())
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)

                        Text("across all your accounts")
                            .font(.app(11))
                            .foregroundColor(.dinTextMuted)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Account cards
                HStack {
                    Text("YOUR ACCOUNTS")
                        .font(.app(9, weight: .semibold))
                        .tracking(1.0)
                        .foregroundColor(.dinTextMuted)
                    Spacer()
                }
                .padding(.top, 6)

                if accounts.isEmpty {
                    AppCard {
                        EmptyStateView(icon: "building.columns", title: "No accounts yet", hint: "Add one below")
                    }
                } else {
                    ForEach(accounts) { account in
                        accountCard(account)
                    }
                }

                // Add Account
                HStack {
                    Text("ADD ACCOUNT")
                        .font(.app(9, weight: .semibold))
                        .tracking(1.0)
                        .foregroundColor(.dinTextMuted)
                    Spacer()
                }
                .padding(.top, 6)

                AppCard {
                    VStack(spacing: 10) {
                        TextField("Account name — e.g. HDFC Savings", text: $newName)
                            .font(.app(13))
                            .foregroundColor(.dinTextPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Color.dinBorderSub.opacity(0.5))
                            .cornerRadius(10)

                        HStack(spacing: 4) {
                            Text("₹")
                                .font(.app(13))
                                .foregroundColor(.dinTextMuted)
                            TextField("Current balance", text: $newBalance)
                                .font(.app(13))
                                .keyboardType(.decimalPad)
                                .foregroundColor(.dinTextPrimary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Color.dinBorderSub.opacity(0.5))
                        .cornerRadius(10)

                        Button(action: addAccount) {
                            Text("Add Account")
                                .font(.app(13, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(newName.isEmpty ? Color.appGreen.opacity(0.3) : Color.appGreen)
                                .cornerRadius(10)
                        }
                        .disabled(newName.isEmpty)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.dinBackground)
        .alert("Delete Account?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let acc = deletingAccount {
                    modelContext.delete(acc)
                    try? modelContext.save()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Transactions linked to this account will remain but show as 'Unknown' account.")
        }
    }

    @ViewBuilder
    private func accountCard(_ account: Account) -> some View {
        HStack(spacing: 11) {
            Image(systemName: "building.columns.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appGreenText)
                .frame(width: 36, height: 36)
                .background(Color.appGreenLight)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(account.name)
                        .font(.app(14, weight: .medium))
                        .foregroundColor(.dinTextPrimary)
                        .lineLimit(1)
                    if account.isDefault {
                        Text("DEFAULT")
                            .font(.app(8, weight: .semibold))
                            .tracking(0.4)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.appGreenLight)
                            .foregroundColor(.appGreenText)
                            .clipShape(Capsule())
                    }
                }
                Text("Started at \(account.startingBalance.inrFormatted)")
                    .font(.app(11))
                    .foregroundColor(.dinTextMuted)
            }

            Spacer(minLength: 8)

            Text(account.currentBalance(transactions: transactions).inrFormatted)
                .font(.app(15, weight: .semibold))
                .foregroundColor(.dinTextPrimary)
                .contentTransition(.numericText())

            if !account.isDefault {
                Menu {
                    Button { setDefault(account) } label: {
                        Label("Set as default", systemImage: "checkmark.circle")
                    }
                    Button(role: .destructive) {
                        deletingAccount = account
                        showDeleteAlert = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.dinTextMuted)
                        .frame(width: 28, height: 28)
                        .contentShape(Circle())
                }
            }
        }
        .padding(12)
        .background(Color.dinSurface)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
    }

    private func addAccount() {
        let balance = Double(newBalance) ?? 0
        let isFirst = accounts.isEmpty
        let acc = Account(name: newName.trimmingCharacters(in: .whitespaces), startingBalance: balance, isDefault: isFirst)
        modelContext.insert(acc)
        try? modelContext.save()
        newName = ""
        newBalance = ""
    }

    private func setDefault(_ account: Account) {
        for acc in accounts { acc.isDefault = false }
        account.isDefault = true
        try? modelContext.save()
    }
}
