import SwiftUI
import SwiftData

@Observable
class AIChatViewModel {
    var input: String = ""
    var isLoading: Bool = false
    var errorMessage: String? = nil
    var toastMessage: String? = nil
    var showToast: Bool = false

    private let service = AIService()

    func sendMessage(
        userText: String,
        messages: [ChatMessage],
        transactions: [Transaction],
        accounts: [Account],
        budgets: [Budget],
        context: ModelContext
    ) async {
        guard !userText.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        let userMsg = ChatMessage(role: "user", content: userText)
        context.insert(userMsg)

        // Load provider + model from UserDefaults; API key from Keychain
        let providerRaw = UserDefaults.standard.string(forKey: "dinero.ai.provider")
                          ?? AIProvider.anthropic.rawValue
        let provider    = AIProvider(rawValue: providerRaw) ?? .anthropic
        let model       = UserDefaults.standard.string(forKey: "dinero.ai.model")
                          ?? provider.defaultModel
        let apiKey      = loadAPIKey()

        let financialContext = buildFinancialContext(
            transactions: transactions, accounts: accounts, budgets: budgets
        )

        isLoading    = true
        errorMessage = nil

        do {
            let allMessages  = messages + [userMsg]
            let responseText = try await service.sendMessage(
                messages: allMessages,
                financialContext: financialContext,
                apiKey: apiKey,
                provider: provider,
                model: model
            )

            let txs         = extractTransactions(from: responseText)
            let displayText = stripJSONBlock(from: responseText)

            let assistantMsg = ChatMessage(role: "assistant", content: displayText)
            context.insert(assistantMsg)

            if !txs.isEmpty {
                let defaultAccount = accounts.first(where: { $0.isDefault }) ?? accounts.first
                for tx in txs {
                    let newTx = Transaction(
                        name: tx.name, amount: tx.amount, category: tx.category,
                        date: tx.date, type: tx.type,
                        accountId: defaultAccount?.id ?? UUID()
                    )
                    context.insert(newTx)
                }
                try? context.save()
                showToastMessage("Logged \(txs.count) transaction\(txs.count == 1 ? "" : "s")")
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // Migrate old Anthropic key to new generic slot on first use
    private func loadAPIKey() -> String {
        if let key = KeychainService.load(key: KeychainService.aiAPIKey) { return key }
        if let legacy = KeychainService.load(key: KeychainService.anthropicAPIKey) {
            KeychainService.save(key: KeychainService.aiAPIKey, value: legacy)
            return legacy
        }
        return ""
    }

    func showToastMessage(_ msg: String) {
        toastMessage = msg
        showToast    = true
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            showToast = false
        }
    }
}
