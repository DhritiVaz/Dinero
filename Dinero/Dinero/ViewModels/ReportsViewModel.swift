import SwiftUI

struct MonthlyData: Identifiable {
    let id = UUID()
    let label: String
    let total: Double
    let isCurrent: Bool
}

struct DayOfWeekData: Identifiable {
    let id = UUID()
    let shortName: String
    let total: Double
    let isWeekend: Bool
    let index: Int
}

@Observable
class ReportsViewModel {
    func monthlyData(from transactions: [Transaction]) -> [MonthlyData] {
        let cal = Calendar.current
        let now = Date()
        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "MMM"

        return (0..<6).reversed().map { offset in
            let date = cal.date(byAdding: .month, value: -offset, to: now)!
            let comps = cal.dateComponents([.year, .month], from: date)
            let start = cal.date(from: comps)!
            let end   = cal.date(byAdding: .month, value: 1, to: start)!

            let total = transactions
                .filter { $0.type == "expense" && $0.date >= start && $0.date < end }
                .reduce(0.0) { $0 + $1.amount }

            return MonthlyData(
                label: monthFormatter.string(from: date),
                total: total,
                isCurrent: offset == 0
            )
        }
    }

    func dayOfWeekData(from transactions: [Transaction]) -> [DayOfWeekData] {
        let cal = Calendar.current
        let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

        return (1...7).map { weekday in
            let total = transactions
                .filter { tx in
                    tx.type == "expense" &&
                    cal.component(.weekday, from: tx.date) == weekday
                }
                .reduce(0.0) { $0 + $1.amount }
            let isWeekend = weekday == 1 || weekday == 7
            return DayOfWeekData(
                shortName: days[weekday - 1],
                total: total,
                isWeekend: isWeekend,
                index: weekday
            )
        }
    }

    func thisMonthTransactions(_ transactions: [Transaction]) -> [Transaction] {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        return transactions.filter { $0.date >= start }
    }

    func lastMonthTransactions(_ transactions: [Transaction]) -> [Transaction] {
        let cal = Calendar.current
        let now = Date()
        let thisStart  = cal.date(from: cal.dateComponents([.year, .month], from: now))!
        let lastStart  = cal.date(byAdding: .month, value: -1, to: thisStart)!
        return transactions.filter { $0.date >= lastStart && $0.date < thisStart }
    }

    func categoryTotals(from transactions: [Transaction]) -> [(category: String, total: Double)] {
        let expenses = transactions.filter { $0.type == "expense" }
        let grouped = Dictionary(grouping: expenses, by: { $0.category })
            .mapValues { $0.reduce(0.0) { $0 + $1.amount } }
        return grouped.sorted { $0.value > $1.value }.map { (category: $0.key, total: $0.value) }
    }

    func weekdayVsWeekend(from transactions: [Transaction]) -> (weekday: Double, weekend: Double) {
        let cal = Calendar.current
        let expenses = transactions.filter { $0.type == "expense" }
        var weekday = 0.0, weekend = 0.0
        for tx in expenses {
            let wd = cal.component(.weekday, from: tx.date)
            if wd == 1 || wd == 7 { weekend += tx.amount }
            else                  { weekday += tx.amount }
        }
        return (weekday, weekend)
    }
}
