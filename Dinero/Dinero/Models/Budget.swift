import Foundation
import SwiftData

@Model
class Budget {
    var id: UUID = UUID()
    var category: String = ""
    var monthlyLimit: Double = 0
    var month: Int = 1
    var year: Int = 2026

    init(category: String, monthlyLimit: Double, month: Int, year: Int) {
        self.id = UUID()
        self.category = category
        self.monthlyLimit = monthlyLimit
        self.month = month
        self.year = year
    }
}
