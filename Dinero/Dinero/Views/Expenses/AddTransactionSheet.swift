import SwiftUI
import SwiftData

struct AddTransactionSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var accounts: [Account]
    @Query private var profiles: [UserProfile]

    var editingTransaction: Transaction? = nil

    @State private var name: String = ""
    @State private var amountText: String = ""
    @State private var category: String = "Food"
    @State private var date: Date = Date()
    @State private var type: String = "expense"
    @State private var selectedAccountId: UUID? = nil

    private var isEditing: Bool { editingTransaction != nil }

    private var allExpenseCategories: [String] {
        let custom = UserDefaults.standard.stringArray(forKey: "dinero.customExpenseCategories") ?? []
        return expenseCategories + custom
    }
    private var allIncomeCategories: [String] {
        let custom = UserDefaults.standard.stringArray(forKey: "dinero.customIncomeCategories") ?? []
        return incomeCategories + custom
    }
    private var currentCategories: [String] {
        type == "expense" ? allExpenseCategories : allIncomeCategories
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Type toggle
                    HStack(spacing: 0) {
                        typeButton("Expense", value: "expense")
                        typeButton("Income",  value: "income")
                    }
                    .background(Color.dinBorderSub)
                    .cornerRadius(6)
                    .padding(.horizontal, 16)

                    formSection("NAME") {
                        TextField("e.g. Lunch at cafe", text: $name)
                            .font(.app(13))
                            .foregroundColor(.dinTextPrimary)
                    }

                    formSection("AMOUNT (₹)") {
                        HStack {
                            Text("₹")
                                .font(.app(16, weight: .medium))
                                .foregroundColor(.dinTextMuted)
                            TextField("0", text: $amountText)
                                .font(.app(16, weight: .medium))
                                .keyboardType(.decimalPad)
                                .foregroundColor(.dinTextPrimary)
                        }
                    }

                    formSection("CATEGORY") {
                        Picker("Category", selection: $category) {
                            ForEach(currentCategories, id: \.self) { cat in
                                Text(cat).tag(cat)
                            }
                        }
                        .pickerStyle(.menu)
                        .font(.app(13))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(.dinTextPrimary)
                    }

                    formSection("DATE") {
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                    }

                    if !accounts.isEmpty {
                        formSection("ACCOUNT") {
                            Picker("Account", selection: $selectedAccountId) {
                                ForEach(accounts) { acc in
                                    Text(acc.name).tag(Optional(acc.id))
                                }
                            }
                            .pickerStyle(.menu)
                            .font(.app(13))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .tint(.dinTextPrimary)
                        }
                    }

                    Button(action: save) {
                        HStack {
                            Image(systemName: isEditing ? "checkmark" : "plus")
                            Text(isEditing ? "Save Changes" : "+ Add \(type == "expense" ? "Expense" : "Income")")
                                .font(.app(13, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Double(amountText) != nil && !name.isEmpty ? Color.appGreen : Color.appGreen.opacity(0.4))
                        .cornerRadius(6)
                        .padding(.horizontal, 16)
                    }
                    .disabled(Double(amountText) == nil || name.isEmpty)
                }
                .padding(.vertical, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle(isEditing ? "Edit Transaction" : "Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.app(14))
                        .foregroundColor(.appGreen)
                }
            }
        }
        .onAppear { prefill() }
        .onChange(of: type) { _, _ in
            if !currentCategories.contains(category) {
                category = currentCategories.first ?? "Other"
            }
        }
    }

    private func prefill() {
        if let tx = editingTransaction {
            name       = tx.name
            amountText = String(tx.amount)
            category   = tx.category
            date       = tx.date
            type       = tx.type
            selectedAccountId = tx.accountId
        } else {
            selectedAccountId = accounts.first(where: { $0.isDefault })?.id ?? accounts.first?.id
        }
    }

    private func save() {
        guard let amount = Double(amountText), !name.isEmpty else { return }
        let accountId = selectedAccountId ?? accounts.first?.id ?? UUID()

        if let tx = editingTransaction {
            tx.name      = name
            tx.amount    = amount
            tx.category  = category
            tx.date      = date
            tx.type      = type
            tx.accountId = accountId
        } else {
            let tx = Transaction(
                name: name,
                amount: amount,
                category: category,
                date: date,
                type: type,
                accountId: accountId
            )
            modelContext.insert(tx)

            if let profile = profiles.first {
                updateStreak(profile: profile, context: modelContext)
            }
        }
        try? modelContext.save()
        dismiss()
    }

    @ViewBuilder
    private func typeButton(_ label: String, value: String) -> some View {
        Button {
            withAnimation { type = value }
        } label: {
            Text(label)
                .font(.app(12, weight: .medium))
                .foregroundColor(type == value ? .white : .dinTextMuted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(type == value ? Color.appGreen : Color.clear)
                .cornerRadius(5)
        }
    }

    @ViewBuilder
    private func formSection<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.app(9, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(.dinTextMuted)
            content()
                .padding(12)
                .background(Color.dinSurface)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.dinBorder))
        }
        .padding(.horizontal, 16)
    }
}
