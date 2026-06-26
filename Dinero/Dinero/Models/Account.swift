import Foundation
import SwiftData

@Model
class Account {
    var id: UUID = UUID()
    var name: String = ""
    var startingBalance: Double = 0
    var isDefault: Bool = false
    var createdAt: Date = Date()

    init(name: String, startingBalance: Double = 0, isDefault: Bool = false) {
        self.id = UUID()
        self.name = name
        self.startingBalance = startingBalance
        self.isDefault = isDefault
        self.createdAt = Date()
    }

    func currentBalance(transactions: [Transaction]) -> Double {
        let txs = transactions.filter { $0.accountId == self.id }
        let income  = txs.filter { $0.type == "income"  }.reduce(0) { $0 + $1.amount }
        let expense = txs.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount }
        return startingBalance + income - expense
    }
}
