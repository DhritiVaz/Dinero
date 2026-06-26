import SwiftUI
import SwiftData

struct BudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var budgets: [Budget]
    @Query private var transactions: [Transaction]
    @Query private var accounts: [Account]

    @State private var vm = BudgetViewModel()
    @State private var showEditBudgets      = false
    @State private var showAffordSheet      = false
    @State private var showManageCategories = false
    @State private var editingCategory: CategoryEdit? = nil

    private var currentBudgets: [Budget] {
        let now = Date()
        let cal = Calendar.current
        let m = cal.component(.month, from: now)
        let y = cal.component(.year,  from: now)
        return budgets.filter { $0.month == m && $0.year == y }
    }

    private var monthLabel: String {
        Date().formatted(.dateTime.month(.wide).year())
    }

    private func limit(for category: String) -> Double {
        currentBudgets.first(where: { $0.category == category })?.monthlyLimit ?? 0
    }

    // Categories with a limit first, so what matters is always on top
    private var orderedCategories: [String] {
        let cats = vm.allExpenseCategories
        return cats.filter { limit(for: $0) > 0 } + cats.filter { limit(for: $0) <= 0 }
    }

    private var totalLimit: Double {
        currentBudgets.reduce(0) { $0 + $1.monthlyLimit }
    }

    private var totalSpentOnBudgeted: Double {
        vm.allExpenseCategories
            .filter { limit(for: $0) > 0 }
            .reduce(0) { $0 + vm.spentAmount(for: $1, transactions: transactions) }
    }

    private var daysLeftInMonth: Int {
        let cal = Calendar.current
        let now = Date()
        let total = cal.range(of: .day, in: .month, for: now)!.count
        return max(1, total - cal.component(.day, from: now) + 1)
    }

    var body: some View {
        VStack(spacing: 0) {

            // Header
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Budget")
                        .font(.app(22, weight: .semibold))
                        .tracking(-0.6)
                        .foregroundColor(.dinTextPrimary)
                    Text(monthLabel)
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }
                Spacer()
                Button { showEditBudgets = true } label: {
                    Text("Edit")
                        .font(.app(13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.appGreen)
                        .cornerRadius(8)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider()

            if vm.allExpenseCategories.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "chart.bar")
                        .font(.system(size: 36))
                        .foregroundColor(.dinBorder)
                    Text("No categories")
                        .font(.app(15, weight: .semibold))
                        .foregroundColor(.dinTextSecondary)
                    Button("Manage Categories") { showManageCategories = true }
                        .font(.app(13))
                        .foregroundColor(.appGreen)
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        if totalLimit > 0 {
                            summaryCard
                        } else {
                            onboardingCard
                        }

                        affordRow

                        HStack {
                            Text("CATEGORIES")
                                .font(.app(9, weight: .semibold))
                                .tracking(1.0)
                                .foregroundColor(.dinTextMuted)
                            Spacer()
                            Button { showManageCategories = true } label: {
                                Text("Manage")
                                    .font(.app(11, weight: .semibold))
                                    .foregroundColor(.appGreen)
                            }
                        }
                        .padding(.top, 6)

                        ForEach(orderedCategories, id: \.self) { cat in
                            BudgetRow(
                                category: cat,
                                spent: vm.spentAmount(for: cat, transactions: transactions),
                                limit: limit(for: cat)
                            ) {
                                editingCategory = CategoryEdit(id: cat)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 110)
                    .animation(.snappy(duration: 0.3), value: orderedCategories)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .frame(maxHeight: .infinity)
        .background(Color.dinBackground)
        .sheet(isPresented: $showEditBudgets) {
            EditBudgetsSheet(categories: vm.allExpenseCategories, currentBudgets: currentBudgets)
        }
        .sheet(isPresented: $showAffordSheet) {
            AffordSheet(vm: vm, transactions: transactions, accounts: accounts)
        }
        .sheet(isPresented: $showManageCategories) {
            ManageCategoriesSheet(vm: vm)
        }
        .sheet(item: $editingCategory) { edit in
            SetLimitSheet(
                category: edit.id,
                spent: vm.spentAmount(for: edit.id, transactions: transactions),
                existing: currentBudgets.first(where: { $0.category == edit.id })
            )
        }
    }

    // MARK: - Summary card

    private var overallProgress: Double {
        guard totalLimit > 0 else { return 0 }
        return min(totalSpentOnBudgeted / totalLimit, 1.0)
    }

    private var overallColor: Color {
        if overallProgress >= 1.0 { return .appRed }
        if overallProgress >= 0.8 { return .appAmber }
        return .appGreen
    }

    private var summaryCard: some View {
        let remaining = totalLimit - totalSpentOnBudgeted
        let perDay = max(remaining, 0) / Double(daysLeftInMonth)

        return AppCard {
            VStack(spacing: 12) {
                VStack(spacing: 3) {
                    Text(remaining >= 0 ? "LEFT TO SPEND" : "OVER BUDGET")
                        .font(.app(9, weight: .semibold))
                        .tracking(1.0)
                        .foregroundColor(.dinTextMuted)

                    Text(abs(remaining).inrFormatted)
                        .font(.app(40, weight: .bold))
                        .tracking(-1.4)
                        .foregroundColor(remaining >= 0 ? overallColor : .appRed)
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    Text("of \(totalLimit.inrFormatted) budgeted this month")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }
                .frame(maxWidth: .infinity)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.dinBorderSub)
                        Capsule()
                            .fill(overallColor)
                            .frame(width: max(geo.size.width * overallProgress, overallProgress > 0 ? 6 : 0))
                    }
                }
                .frame(height: 6)
                .animation(.easeOut(duration: 0.5), value: overallProgress)

                HStack {
                    Text("\(Int(overallProgress * 100))% used")
                        .font(.app(10, weight: .semibold))
                        .foregroundColor(overallColor)
                    Spacer()
                    Text(remaining > 0
                         ? "\(perDay.inrFormatted)/day for \(daysLeftInMonth) more days"
                         : "\(daysLeftInMonth) days left in the month")
                        .font(.app(10))
                        .foregroundColor(.dinTextMuted)
                }
            }
        }
    }

    // MARK: - Onboarding card (no budgets yet)

    private var onboardingCard: some View {
        AppCard {
            VStack(spacing: 10) {
                Image(systemName: "scope")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.appGreenText)
                    .frame(width: 48, height: 48)
                    .background(Color.appGreenLight)
                    .clipShape(Circle())

                VStack(spacing: 3) {
                    Text("Plan your month")
                        .font(.app(15, weight: .semibold))
                        .foregroundColor(.dinTextPrimary)
                    Text("Tap any category below to give it a monthly limit. Dinero tracks the rest for you.")
                        .font(.app(12))
                        .foregroundColor(.dinTextSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    // MARK: - Afford row

    private var affordRow: some View {
        Button { showAffordSheet = true } label: {
            HStack(spacing: 11) {
                Image(systemName: "plusminus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.appGreenText)
                    .frame(width: 36, height: 36)
                    .background(Color.appGreenLight)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("Can I afford it?")
                        .font(.app(14, weight: .medium))
                        .foregroundColor(.dinTextPrimary)
                    Text("Check before you splurge")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.dinTextMuted)
            }
            .padding(14)
            .background(Color.dinSurface)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(BudgetCardButtonStyle())
    }
}

struct CategoryEdit: Identifiable {
    let id: String
}

// MARK: - Set Limit Sheet (per-category)

struct SetLimitSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let category: String
    let spent: Double
    let existing: Budget?

    @State private var amount = ""
    @FocusState private var amountFocused: Bool

    private let quickAmounts: [Double] = [1_000, 2_000, 5_000, 10_000]

    private var parsedAmount: Double {
        Double(amount.filter { $0.isNumber }) ?? 0
    }

    var body: some View {
        VStack(spacing: 20) {

            // Category header
            VStack(spacing: 8) {
                let style = categoryStyle(category)
                Image(systemName: categoryIcon(category))
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(style.text)
                    .frame(width: 46, height: 46)
                    .background(style.background)
                    .clipShape(Circle())

                VStack(spacing: 2) {
                    Text(category)
                        .font(.app(17, weight: .semibold))
                        .foregroundColor(.dinTextPrimary)
                    Text(spent > 0 ? "\(spent.inrFormatted) spent this month" : "Nothing spent yet this month")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }
            }
            .padding(.top, 24)

            // Amount input
            VStack(spacing: 12) {
                HStack(spacing: 4) {
                    Text("₹")
                        .font(.app(24, weight: .medium))
                        .foregroundColor(.dinTextMuted)
                    TextField("0", text: $amount)
                        .font(.app(28, weight: .bold))
                        .keyboardType(.numberPad)
                        .focused($amountFocused)
                        .foregroundColor(.dinTextPrimary)
                        .frame(maxWidth: 150)
                        .fixedSize()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Color.dinSurface)
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(amountFocused ? Color.appGreen : Color.dinBorder, lineWidth: 1))

                HStack(spacing: 8) {
                    ForEach(quickAmounts, id: \.self) { quick in
                        Button {
                            amount = String(Int(quick))
                        } label: {
                            Text(quick.inrFormatted)
                                .font(.app(12, weight: .medium))
                                .foregroundColor(parsedAmount == quick ? .white : .dinTextSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(parsedAmount == quick ? Color.appGreen : Color.dinBorderSub)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)

            // Actions
            VStack(spacing: 10) {
                Button { save() } label: {
                    Text("Save Limit")
                        .font(.app(14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(parsedAmount > 0 ? Color.appGreen : Color.appGreen.opacity(0.3))
                        .cornerRadius(10)
                }
                .disabled(parsedAmount <= 0)

                if let existing, existing.monthlyLimit > 0 {
                    Button { removeLimit(existing) } label: {
                        Text("Remove limit")
                            .font(.app(12, weight: .medium))
                            .foregroundColor(.appRed)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background(Color.dinBackground)
        .presentationDetents([.height(420)])
        .presentationDragIndicator(.visible)
        .onAppear {
            if let existing, existing.monthlyLimit > 0 {
                amount = String(Int(existing.monthlyLimit))
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                amountFocused = true
            }
        }
    }

    private func save() {
        guard parsedAmount > 0 else { return }
        if let existing {
            existing.monthlyLimit = parsedAmount
        } else {
            let now = Date()
            let cal = Calendar.current
            let b = Budget(category: category,
                           monthlyLimit: parsedAmount,
                           month: cal.component(.month, from: now),
                           year: cal.component(.year, from: now))
            modelContext.insert(b)
        }
        try? modelContext.save()
        dismiss()
    }

    private func removeLimit(_ budget: Budget) {
        budget.monthlyLimit = 0
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Afford Sheet

struct AffordSheet: View {
    @Environment(\.dismiss) private var dismiss
    let vm: BudgetViewModel
    let transactions: [Transaction]
    let accounts: [Account]

    @State private var affordItem = ""
    @State private var affordCost = ""
    @State private var affordResult: String? = nil

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 10) {
                    TextField("What do you want to buy?", text: $affordItem)
                        .font(.app(13))
                        .padding(12)
                        .background(Color.dinSurface)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.dinBorder))

                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Text("₹").font(.app(13)).foregroundColor(.dinTextMuted)
                            TextField("How much does it cost?", text: $affordCost)
                                .font(.app(13))
                                .keyboardType(.decimalPad)
                        }
                        .padding(12)
                        .background(Color.dinSurface)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.dinBorder))

                        Button("Check") { checkAffordability() }
                            .font(.app(13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(affordCost.isEmpty ? Color.appGreen.opacity(0.3) : Color.appGreen)
                            .cornerRadius(10)
                            .disabled(affordCost.isEmpty)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                if let result = affordResult {
                    affordCard(result)
                        .padding(.horizontal, 16)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Spacer()
            }
            .animation(.snappy(duration: 0.25), value: affordResult)
            .background(Color.dinBackground)
            .navigationTitle("Can I Afford It?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.app(14, weight: .semibold))
                        .foregroundColor(.appGreen)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func checkAffordability() {
        guard let cost = Double(affordCost), cost > 0 else { return }
        affordResult = vm.affordabilityCheck(item: affordItem, cost: cost,
                                              transactions: transactions, accounts: accounts)
    }

    @ViewBuilder
    private func affordCard(_ result: String) -> some View {
        let parts = result.split(separator: ":").map(String.init)
        let isYes = parts.first == "yes"
        HStack(spacing: 11) {
            Image(systemName: isYes ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 20))
                .foregroundColor(isYes ? .appGreen : .appRed)

            VStack(alignment: .leading, spacing: 2) {
                Text(isYes ? "Yes, go for it!" : "It'll be tight")
                    .font(.app(14, weight: .semibold))
                    .foregroundColor(isYes ? .appGreenText : .appRed)
                if isYes, let left = parts[safe: 1].flatMap({ Double($0) }) {
                    Text("You'd still have \(left.inrFormatted) left this month")
                        .font(.app(11)).foregroundColor(.dinTextSecondary)
                } else if !isYes,
                          let short  = parts[safe: 1].flatMap({ Double($0) }),
                          let perDay = parts[safe: 2].flatMap({ Double($0) }),
                          let days   = parts[safe: 3].flatMap({ Int($0) }) {
                    Text("You're short \(short.inrFormatted) — save \(perDay.inrFormatted)/day for \(days) days")
                        .font(.app(11)).foregroundColor(.dinTextSecondary)
                }
            }
            Spacer()
        }
        .padding(14)
        .background(isYes ? Color.appGreenLight : Color.appRedLight)
        .cornerRadius(12)
    }
}

// MARK: - Manage Categories Sheet

struct ManageCategoriesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var vm: BudgetViewModel

    @State private var newExpenseCat = ""
    @State private var newIncomeCat  = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    categorySection(label: "EXPENSE",
                                    categories: vm.allExpenseCategories,
                                    defaults: expenseCategories,
                                    newCat: $newExpenseCat,
                                    onAdd: addExpenseCategory,
                                    onDelete: deleteExpenseCategory)
                    Divider()
                    categorySection(label: "INCOME",
                                    categories: vm.allIncomeCategories,
                                    defaults: incomeCategories,
                                    newCat: $newIncomeCat,
                                    onAdd: addIncomeCategory,
                                    onDelete: deleteIncomeCategory)
                }
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle("Manage Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.app(14, weight: .semibold))
                        .foregroundColor(.appGreen)
                }
            }
        }
    }

    @ViewBuilder
    private func categorySection(
        label: String,
        categories: [String],
        defaults: [String],
        newCat: Binding<String>,
        onAdd: @escaping () -> Void,
        onDelete: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(label)
                .font(.app(9, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(.dinTextMuted)

            FlowLayout(spacing: 6) {
                ForEach(categories, id: \.self) { cat in
                    let style = categoryStyle(cat)
                    HStack(spacing: 5) {
                        Image(systemName: categoryIcon(cat))
                            .font(.system(size: 9, weight: .medium))
                        Text(cat)
                            .font(.app(11, weight: .medium))
                        if !defaults.contains(cat) {
                            Button { onDelete(cat) } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 8, weight: .bold))
                                    .opacity(0.6)
                            }
                        }
                    }
                    .foregroundColor(style.text)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(style.background)
                    .clipShape(Capsule())
                }
            }

            HStack(spacing: 8) {
                TextField("New category...", text: newCat)
                    .font(.app(12))
                    .padding(.horizontal, 10).padding(.vertical, 9)
                    .background(Color.dinSurface)
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.dinBorder))
                Button("Add") { onAdd() }
                    .font(.app(12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(newCat.wrappedValue.isEmpty ? Color.appGreen.opacity(0.3) : Color.appGreen)
                    .cornerRadius(8)
                    .disabled(newCat.wrappedValue.isEmpty)
            }
        }
    }

    private func addExpenseCategory() {
        let cat = newExpenseCat.trimmingCharacters(in: .whitespaces)
        guard !cat.isEmpty, !vm.allExpenseCategories.contains(cat) else { return }
        vm.customExpenseCategories = vm.customExpenseCategories + [cat]
        newExpenseCat = ""
    }
    private func deleteExpenseCategory(_ cat: String) {
        vm.customExpenseCategories = vm.customExpenseCategories.filter { $0 != cat }
    }
    private func addIncomeCategory() {
        let cat = newIncomeCat.trimmingCharacters(in: .whitespaces)
        guard !cat.isEmpty, !vm.allIncomeCategories.contains(cat) else { return }
        vm.customIncomeCategories = vm.customIncomeCategories + [cat]
        newIncomeCat = ""
    }
    private func deleteIncomeCategory(_ cat: String) {
        vm.customIncomeCategories = vm.customIncomeCategories.filter { $0 != cat }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Edit Budgets Sheet (all categories at once)

struct EditBudgetsSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let categories: [String]
    let currentBudgets: [Budget]

    @State private var limits: [String: String] = [:]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(categories, id: \.self) { cat in
                        let style = categoryStyle(cat)
                        VStack(spacing: 0) {
                            HStack(spacing: 11) {
                                Image(systemName: categoryIcon(cat))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(style.text)
                                    .frame(width: 28, height: 28)
                                    .background(style.background)
                                    .clipShape(Circle())

                                Text(cat)
                                    .font(.app(13, weight: .medium))
                                    .foregroundColor(.dinTextPrimary)

                                Spacer()

                                HStack(spacing: 2) {
                                    Text("₹").font(.app(12)).foregroundColor(.dinTextMuted)
                                    TextField("No limit", text: Binding(
                                        get: { limits[cat] ?? "" },
                                        set: { limits[cat] = $0 }
                                    ))
                                    .font(.app(13, weight: .medium))
                                    .keyboardType(.numberPad)
                                    .frame(width: 90)
                                    .multilineTextAlignment(.trailing)
                                    .foregroundColor(.dinTextPrimary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Color.dinBorderSub)
                                .cornerRadius(8)
                            }
                            .padding(.vertical, 9)
                            .padding(.horizontal, 16)
                            Divider().padding(.leading, 55)
                        }
                    }

                    Text("Leave a field empty for no limit.")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle("Set Budgets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.font(.app(14)).foregroundColor(.appGreen)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveBudgets() }
                        .font(.app(14, weight: .semibold))
                        .foregroundColor(.appGreen)
                }
            }
            .onAppear {
                for cat in categories {
                    if let b = currentBudgets.first(where: { $0.category == cat }), b.monthlyLimit > 0 {
                        limits[cat] = String(Int(b.monthlyLimit))
                    }
                }
            }
        }
    }

    private func saveBudgets() {
        let now = Date()
        let cal = Calendar.current
        let m = cal.component(.month, from: now)
        let y = cal.component(.year,  from: now)
        for cat in categories {
            let limit = Double(limits[cat] ?? "") ?? 0
            if let existing = currentBudgets.first(where: { $0.category == cat }) {
                existing.monthlyLimit = limit
            } else if limit > 0 {
                let b = Budget(category: cat, monthlyLimit: limit, month: m, year: y)
                modelContext.insert(b)
            }
        }
        try? modelContext.save()
        dismiss()
    }
}
