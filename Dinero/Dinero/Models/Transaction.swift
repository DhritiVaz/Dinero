import Foundation
import SwiftData

@Model
class Transaction {
    var id: UUID = UUID()
    var name: String = ""
    var amount: Double = 0
    var category: String = "Other"
    var date: Date = Date()
    var type: String = "expense"
    var accountId: UUID = UUID()
    var isRecurring: Bool = false
    var createdAt: Date = Date()

    init(
        name: String,
        amount: Double,
        category: String = "Other",
        date: Date = Date(),
        type: String = "expense",
        accountId: UUID = UUID(),
        isRecurring: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.amount = amount
        self.category = category
        self.date = date
        self.type = type
        self.accountId = accountId
        self.isRecurring = isRecurring
        self.createdAt = Date()
    }
}

let expenseCategories = ["Food", "Transport", "Shopping", "Health", "Entertainment", "Other"]
let incomeCategories  = ["Salary", "Freelance", "Gift", "Investment", "Other"]
