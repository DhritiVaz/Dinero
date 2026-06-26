import Foundation

struct CSVExportService {
    static func export(transactions: [Transaction], accounts: [Account]) -> URL {
        var csv = "Date,Name,Category,Type,Amount,Account\n"
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]

        for tx in transactions.sorted(by: { $0.date > $1.date }) {
            let accountName = accounts.first(where: { $0.id == tx.accountId })?.name ?? "Unknown"
            let sign = tx.type == "expense" ? "-" : "+"
            let safeN = tx.name.replacingOccurrences(of: ",", with: ";")
            csv += "\(formatter.string(from: tx.date)),\(safeN),\(tx.category),\(tx.type),\(sign)\(tx.amount),\(accountName)\n"
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("dinero_export_\(Int(Date().timeIntervalSince1970)).csv")
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)
        return tempURL
    }
}
