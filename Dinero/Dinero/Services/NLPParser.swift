import Foundation

struct ParsedTransaction {
    var name: String
    var amount: Double
    var date: Date
    var type: String
    var category: String
}

func parseQuickAdd(_ input: String) -> ParsedTransaction? {
    let lower  = input.lowercased()
    let tokens = lower.components(separatedBy: .whitespaces).filter { !$0.isEmpty }

    guard let amount = tokens.compactMap({ Double($0) }).first, amount > 0 else { return nil }

    let date = parseDateFromTokens(tokens)

    let skipWords = Set(["today", "yesterday", "tomorrow", "on", "for", "at", "in", "the", "a", "an"])
    let amountStrings = Set(tokens.filter { Double($0) != nil })
    let monthNames = Set(["jan", "feb", "mar", "apr", "may", "jun",
                          "jul", "aug", "sep", "oct", "nov", "dec",
                          "january", "february", "march", "april", "june",
                          "july", "august", "september", "october", "november", "december"])

    let nameWords = tokens.filter {
        !skipWords.contains($0) &&
        !amountStrings.contains($0) &&
        !monthNames.contains($0) &&
        Int($0) == nil &&
        !$0.contains("/") &&
        !$0.contains("-")
    }
    let name = nameWords.joined(separator: " ").capitalized.trimmingCharacters(in: .whitespaces)
    guard !name.isEmpty else { return nil }

    let (category, type) = detectCategoryAndType(name: lower)
    return ParsedTransaction(name: name, amount: amount, date: date, type: type, category: category)
}

private func parseDateFromTokens(_ tokens: [String]) -> Date {
    let today = Date()
    let cal   = Calendar.current

    if tokens.contains("yesterday") {
        return cal.date(byAdding: .day, value: -1, to: today) ?? today
    }
    if tokens.contains("tomorrow") {
        return cal.date(byAdding: .day, value: 1, to: today) ?? today
    }
    if tokens.contains("today") { return today }

    let monthMap = ["jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
                    "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12,
                    "january": 1, "february": 2, "march": 3, "april": 4, "june": 6,
                    "july": 7, "august": 8, "september": 9, "october": 10,
                    "november": 11, "december": 12]

    for (i, token) in tokens.enumerated() {
        if let month = monthMap[token] {
            if i > 0, let day = Int(tokens[i - 1]) {
                return makeDate(day: day, month: month)
            }
            if i < tokens.count - 1, let day = Int(tokens[i + 1]) {
                return makeDate(day: day, month: month)
            }
        }
        if token.contains("/"), let date = parseSlashDate(token) { return date }
        if token.contains("-"), let date = parseSlashDate(token.replacingOccurrences(of: "-", with: "/")) { return date }
    }
    return today
}

private func makeDate(day: Int, month: Int) -> Date {
    let cal  = Calendar.current
    let year = cal.component(.year, from: Date())
    var comps = DateComponents()
    comps.year  = year
    comps.month = month
    comps.day   = day
    return cal.date(from: comps) ?? Date()
}

private func parseSlashDate(_ s: String) -> Date? {
    let parts = s.components(separatedBy: "/").compactMap { Int($0) }
    guard parts.count == 2 else { return nil }
    return makeDate(day: parts[0], month: parts[1])
}

func detectCategoryAndType(name: String) -> (category: String, type: String) {
    let foodWords = ["lunch", "dinner", "breakfast", "coffee", "tea", "food", "restaurant",
                     "cafe", "grocery", "groceries", "idli", "biryani", "pizza", "snack",
                     "juice", "water", "milk", "bread", "rice", "dal", "sabzi", "hotel",
                     "swiggy", "zomato", "eat", "burger", "dosa", "chai", "thali"]
    let transportWords = ["uber", "ola", "metro", "bus", "auto", "cab", "train", "flight",
                          "petrol", "fuel", "rickshaw", "bike", "taxi", "travel", "rapido",
                          "toll", "parking"]
    let healthWords = ["medicine", "doctor", "hospital", "gym", "pharmacy", "chemist",
                       "clinic", "tablet", "injection", "dentist", "medical", "health",
                       "apollo", "1mg", "pharmeasy"]
    let shoppingWords = ["amazon", "flipkart", "mall", "clothes", "clothing", "shoes",
                         "shirt", "pant", "dress", "shop", "store", "myntra", "ajio",
                         "reliance", "purchase", "bought"]
    let entertainmentWords = ["netflix", "movie", "game", "spotify", "cinema", "theatre",
                              "concert", "show", "ott", "prime", "hotstar", "youtube",
                              "disney", "zee5", "play"]
    let incomeWords = ["income", "salary", "freelance", "gift", "investment", "dividend",
                       "bonus", "refund", "cashback", "interest", "consulting", "stipend",
                       "earnings", "earning", "wages", "pay", "paycheck", "allowance",
                       "reimbursement", "commission", "revenue", "received", "credited",
                       "pocket money", "rent received", "payment received", "got paid",
                       "transfer in", "wire in", "deposit"]

    if incomeWords.contains(where: { name.contains($0) }) {
        let cat: String
        if name.contains("salary") || name.contains("wages") || name.contains("pay")    { cat = "Salary" }
        else if name.contains("freelance") || name.contains("consulting")
             || name.contains("commission") || name.contains("revenue")                  { cat = "Freelance" }
        else if name.contains("gift")                                                    { cat = "Gift" }
        else if name.contains("investment") || name.contains("dividend")
             || name.contains("interest")                                                { cat = "Investment" }
        else if name.contains("refund") || name.contains("cashback")
             || name.contains("reimbursement")                                           { cat = "Refund" }
        else if name.contains("bonus") || name.contains("allowance")
             || name.contains("stipend")                                                 { cat = "Bonus" }
        else                                                                             { cat = "Other" }
        return (cat, "income")
    }
    if foodWords.contains(where:          { name.contains($0) }) { return ("Food",          "expense") }
    if transportWords.contains(where:     { name.contains($0) }) { return ("Transport",     "expense") }
    if healthWords.contains(where:        { name.contains($0) }) { return ("Health",        "expense") }
    if shoppingWords.contains(where:      { name.contains($0) }) { return ("Shopping",      "expense") }
    if entertainmentWords.contains(where: { name.contains($0) }) { return ("Entertainment", "expense") }
    return ("Other", "expense")
}
