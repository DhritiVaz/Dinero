import Foundation
import SwiftData

// MARK: - Provider

enum AIProvider: String, CaseIterable, Identifiable {
    case anthropic  = "Anthropic"
    case openAI     = "OpenAI"
    case openRouter = "OpenRouter"

    var id: String { rawValue }

    var endpoint: String {
        switch self {
        case .anthropic:  return "https://api.anthropic.com/v1/messages"
        case .openAI:     return "https://api.openai.com/v1/chat/completions"
        case .openRouter: return "https://openrouter.ai/api/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .anthropic:  return "claude-sonnet-4-5"
        case .openAI:     return "gpt-4o"
        case .openRouter: return "openai/gpt-4o"
        }
    }

    var modelSuggestions: [String] {
        switch self {
        case .anthropic:  return ["claude-sonnet-4-5", "claude-haiku-4-5-20251001", "claude-opus-4-8"]
        case .openAI:     return ["gpt-4o", "gpt-4o-mini", "gpt-4-turbo"]
        case .openRouter: return ["openai/gpt-4o", "anthropic/claude-sonnet-4-5", "meta-llama/llama-3.1-70b-instruct", "google/gemini-flash-1.5"]
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .anthropic:  return "sk-ant-..."
        case .openAI:     return "sk-..."
        case .openRouter: return "sk-or-..."
        }
    }

    var helpURL: String {
        switch self {
        case .anthropic:  return "console.anthropic.com"
        case .openAI:     return "platform.openai.com/api-keys"
        case .openRouter: return "openrouter.ai/keys"
        }
    }
}

// MARK: - Errors

enum APIError: Error, LocalizedError {
    case badResponse(Int)
    case noAPIKey
    case decodingError

    var errorDescription: String? {
        switch self {
        case .badResponse(let code): return "API error (HTTP \(code)). Check your API key."
        case .noAPIKey:              return "No API key set. Add it in Profile → AI Settings."
        case .decodingError:         return "Failed to parse AI response."
        }
    }
}

// MARK: - Service

class AIService {
    func sendMessage(
        messages: [ChatMessage],
        financialContext: String,
        apiKey: String,
        provider: AIProvider,
        model: String
    ) async throws -> String {
        guard !apiKey.isEmpty else { throw APIError.noAPIKey }

        let systemPrompt = buildSystemPrompt(financialContext: financialContext)

        switch provider {
        case .anthropic:
            return try await sendAnthropic(messages: messages, system: systemPrompt,
                                           apiKey: apiKey, model: model)
        case .openAI, .openRouter:
            return try await sendOpenAICompat(messages: messages, system: systemPrompt,
                                              apiKey: apiKey, model: model,
                                              endpoint: provider.endpoint)
        }
    }

    // MARK: Anthropic format

    private struct AnthropicResponse: Decodable {
        struct Content: Decodable { let text: String }
        let content: [Content]
    }

    private func sendAnthropic(
        messages: [ChatMessage], system: String,
        apiKey: String, model: String
    ) async throws -> String {
        let apiMessages = messages.suffix(10).map { ["role": $0.role, "content": $0.content] }
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "system": system,
            "messages": apiMessages
        ]
        var req = URLRequest(url: URL(string: AIProvider.anthropic.endpoint)!)
        req.httpMethod = "POST"
        req.setValue(apiKey,          forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01",    forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 30

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw APIError.badResponse(code) }

        guard let decoded = try? JSONDecoder().decode(AnthropicResponse.self, from: data),
              let text = decoded.content.first?.text else {
            throw APIError.decodingError
        }
        return text
    }

    // MARK: OpenAI-compatible format (OpenAI + OpenRouter)

    private struct OAIResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private func sendOpenAICompat(
        messages: [ChatMessage], system: String,
        apiKey: String, model: String, endpoint: String
    ) async throws -> String {
        var apiMessages: [[String: String]] = [["role": "system", "content": system]]
        apiMessages += messages.suffix(10).map { ["role": $0.role, "content": $0.content] }

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "messages": apiMessages
        ]
        var req = URLRequest(url: URL(string: endpoint)!)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json",  forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 30

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw APIError.badResponse(code) }

        guard let decoded = try? JSONDecoder().decode(OAIResponse.self, from: data),
              let text = decoded.choices.first?.message.content else {
            throw APIError.decodingError
        }
        return text
    }

    // MARK: System prompt

    private func buildSystemPrompt(financialContext: String) -> String {
        """
        You are Dinero's AI financial assistant. The user will describe their spending in natural language.

        \(financialContext)

        Your job:
        1. Extract any transactions mentioned and return them as structured JSON
        2. Answer questions about their finances using the context above
        3. Give practical, concise advice (2-3 sentences max)

        When extracting transactions, append this JSON block after your response:
        ```json
        {
          "transactions": [
            {
              "name": "string",
              "amount": number,
              "type": "expense or income",
              "category": "Food|Transport|Shopping|Health|Entertainment|Salary|Freelance|Gift|Investment|Other",
              "date": "YYYY-MM-DD"
            }
          ]
        }
        ```

        If no transactions are mentioned, omit the JSON block entirely.
        Use Indian Rupee. Dates default to today if not specified.
        """
    }
}

// MARK: - Helpers (shared with AIChatViewModel)

struct ParsedAITransaction {
    var name: String
    var amount: Double
    var type: String
    var category: String
    var date: Date
}

func extractTransactions(from text: String) -> [ParsedAITransaction] {
    guard let range = text.range(of: "```json"),
          let endRange = text.range(of: "```", range: range.upperBound..<text.endIndex) else {
        return []
    }
    let jsonString = String(text[range.upperBound..<endRange.lowerBound])
        .trimmingCharacters(in: .whitespacesAndNewlines)

    guard let data = jsonString.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let txArray = json["transactions"] as? [[String: Any]] else {
        return []
    }

    let fmt = ISO8601DateFormatter()
    fmt.formatOptions = [.withFullDate]

    return txArray.compactMap { tx in
        guard let name   = tx["name"]     as? String,
              let amount = tx["amount"]   as? Double,
              let type   = tx["type"]     as? String,
              let cat    = tx["category"] as? String else { return nil }
        let date = (tx["date"] as? String).flatMap { fmt.date(from: $0) } ?? Date()
        return ParsedAITransaction(name: name, amount: amount, type: type, category: cat, date: date)
    }
}

func stripJSONBlock(from text: String) -> String {
    guard let start = text.range(of: "```json") else { return text }
    guard let end   = text.range(of: "```", range: start.upperBound..<text.endIndex) else { return text }
    var result = text
    result.removeSubrange(start.lowerBound...end.upperBound)
    return result.trimmingCharacters(in: .whitespacesAndNewlines)
}

func buildFinancialContext(transactions: [Transaction], accounts: [Account], budgets: [Budget]) -> String {
    let now = Date()
    let cal = Calendar.current
    let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now))!

    let monthTxs     = transactions.filter { $0.date >= startOfMonth }
    let monthExpenses = monthTxs.filter { $0.type == "expense" }.reduce(0.0) { $0 + $1.amount }
    let monthIncome   = monthTxs.filter { $0.type == "income"  }.reduce(0.0) { $0 + $1.amount }
    let totalBalance  = accounts.reduce(0.0) { $0 + $1.currentBalance(transactions: transactions) }

    let catTotals = Dictionary(grouping: monthTxs.filter { $0.type == "expense" }, by: { $0.category })
        .mapValues { $0.reduce(0.0) { $0 + $1.amount } }
    let topCat = catTotals.max(by: { $0.value < $1.value })

    let budgetSummary = budgets.map { b in
        let spent = monthTxs.filter { $0.category == b.category && $0.type == "expense" }
            .reduce(0.0) { $0 + $1.amount }
        let pct = b.monthlyLimit > 0 ? Int((spent / b.monthlyLimit) * 100) : 0
        return "\(b.category): ₹\(Int(spent))/₹\(Int(b.monthlyLimit)) (\(pct)%)"
    }.joined(separator: ", ")

    return """
    Current financial context:
    - Total balance across all accounts: \(totalBalance.inrFormatted)
    - This month expenses: \(monthExpenses.inrFormatted)
    - This month income: \(monthIncome.inrFormatted)
    - Net this month: \((monthIncome - monthExpenses).inrFormatted)
    - Top spending category: \(topCat.map { "\($0.key) at \($0.value.inrFormatted)" } ?? "None")
    - Budget status: \(budgetSummary.isEmpty ? "No budgets set" : budgetSummary)
    - Today's date: \(ISO8601DateFormatter().string(from: now))
    """
}
