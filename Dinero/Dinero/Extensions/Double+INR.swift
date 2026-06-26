import Foundation

extension Double {
    var inrFormatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "en_IN")
        formatter.currencySymbol = "₹"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? "₹0"
    }

    var inrFormattedWithDecimal: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "en_IN")
        formatter.currencySymbol = "₹"
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: self)) ?? "₹0.00"
    }

    var inrCompact: String {
        if self >= 100_000 {
            return "₹\(String(format: "%.1f", self / 100_000))L"
        } else if self >= 1_000 {
            return "₹\(String(format: "%.1f", self / 1_000))K"
        }
        return inrFormatted
    }
}
