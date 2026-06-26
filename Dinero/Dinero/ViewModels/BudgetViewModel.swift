import SwiftUI
import SwiftData

@Observable
class BudgetViewModel {
    var showEditSheet: Bool = false
    var editingCategory: String = ""
    var editingLimit: String = ""

    var customExpenseCategories: [String] {
        get { UserDefaults.standard.stringArray(forKey: "dinero.customExpenseCategories") ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "dinero.customExpenseCategories") }
    }

    var customIncomeCategories: [String] {
        get { UserDefaults.standard.stringArray(forKey: "dinero.customIncomeCategories") ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: "dinero.customIncomeCategories") }
    }

    var allExpenseCategories: [String] {
        expenseCategories + customExpenseCategories
    }

    var allIncomeCategories: [String] {
        incomeCategories + customIncomeCategories
    }

    func spentAmount(for category: String, transactions: [Transaction]) -> Double {
        let now = Date()
        let cal = Calendar.current
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now))!
        return transactions
            .filter { $0.category == category && $0.type == "expense" && $0.date >= startOfMonth }
            .reduce(0) { $0 + $1.amount }
    }

    func affordabilityCheck(item: String, cost: Double, transactions: [Transaction], accounts: [Account]) -> String {
        let now = Date()
        let cal = Calendar.current
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now))!

        let monthExpenses = transactions
            .filter { $0.type == "expense" && $0.date >= startOfMonth }
            .reduce(0.0) { $0 + $1.amount }
        let monthIncome = transactions
            .filter { $0.type == "income" && $0.date >= startOfMonth }
            .reduce(0.0) { $0 + $1.amount }
        let remaining = monthIncome - monthExpenses

        if remaining >= cost {
            let leftAfter = remaining - cost
            return "yes:\(leftAfter)"
        } else {
            let shortfall = cost - remaining
            let daysLeft = cal.range(of: .day, in: .month, for: now)!.count
            let dayOfMonth = cal.component(.day, from: now)
            let daysRemaining = max(1, daysLeft - dayOfMonth)
            let perDay = shortfall / Double(daysRemaining)
            return "no:\(shortfall):\(perDay):\(daysRemaining)"
        }
    }

    func recurringExpenses(from transactions: [Transaction]) -> [String] {
        let names = transactions.filter { $0.type == "expense" }.map { $0.name }
        var counts: [String: Int] = [:]
        for name in names { counts[name, default: 0] += 1 }
        return counts.filter { $0.value > 1 }.keys.sorted()
    }
}
