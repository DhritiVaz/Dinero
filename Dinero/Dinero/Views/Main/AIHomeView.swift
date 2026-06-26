import SwiftUI
import SwiftData

/// The AI-first home screen. Greets the user, shows their money at a glance,
/// and lets them log expenses or ask questions in one calm conversation.
struct AIHomeView: View {
    var onOpenOverview: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @Environment(AuthService.self) private var authService
    @Query(sort: \ChatMessage.timestamp) private var messages: [ChatMessage]
    @Query private var transactions: [Transaction]
    @Query private var accounts: [Account]
    @Query private var budgets: [Budget]
    @Query private var profiles: [UserProfile]

    @State private var vm = AIChatViewModel()
    @State private var input = ""
    @State private var showManualAdd = false
    @FocusState private var inputFocused: Bool

    private var cal: Calendar { Calendar.current }
    private var now: Date { Date() }

    // Each day starts a fresh, calm conversation
    private var todayMessages: [ChatMessage] {
        let start = cal.startOfDay(for: now)
        return messages.filter { $0.timestamp >= start }
    }

    private var startOfMonth: Date {
        cal.date(from: cal.dateComponents([.year, .month], from: now))!
    }
    private var monthTxs: [Transaction] { transactions.filter { $0.date >= startOfMonth } }
    private var monthIncome:   Double { monthTxs.filter { $0.type == "income" }.reduce(0)  { $0 + $1.amount } }
    private var monthExpenses: Double { monthTxs.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount } }
    private var netBalance:    Double { monthIncome - monthExpenses }

    private var todayExpenses: [Transaction] {
        let start = cal.startOfDay(for: now)
        return transactions.filter { $0.type == "expense" && $0.date >= start }
    }

    private var greeting: String {
        let name = firstName
        switch cal.component(.hour, from: now) {
        case 5..<12:  return name.isEmpty ? "Good morning"   : "Good morning, \(name)"
        case 12..<17: return name.isEmpty ? "Good afternoon" : "Good afternoon, \(name)"
        case 17..<22: return name.isEmpty ? "Good evening"   : "Good evening, \(name)"
        default:      return name.isEmpty ? "Up late?"       : "Up late, \(name)?"
        }
    }

    private var firstName: String {
        let name = profiles.first?.displayName ?? authService.displayName
        return name.split(separator: " ").first.map(String.init) ?? ""
    }

    private var todayStatusLine: String {
        if todayExpenses.isEmpty {
            return "Nothing logged yet today.\nWhat did you spend?"
        }
        let total = todayExpenses.reduce(0) { $0 + $1.amount }
        let count = todayExpenses.count
        return "You've spent \(total.inrFormatted) today across \(count) item\(count == 1 ? "" : "s").\nAnything else to add?"
    }

    var body: some View {
        VStack(spacing: 0) {

            // Money at a glance — quiet, floats on the background;
            // tap to open the full dashboard
            Button(action: onOpenOverview) {
                HStack(spacing: 0) {
                    glanceStat("BALANCE", value: netBalance,
                               color: netBalance >= 0 ? .appGreen : .appRed, signed: true)
                    Rectangle().fill(Color.dinBorder).frame(width: 1, height: 22)
                    glanceStat("INCOME", value: monthIncome, color: .dinTextSecondary)
                    Rectangle().fill(Color.dinBorder).frame(width: 1, height: 22)
                    glanceStat("SPENT", value: monthExpenses, color: .dinTextSecondary)
                }
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .overlay(Divider(), alignment: .bottom)

            // Conversation / greeting
            if todayMessages.isEmpty && !vm.isLoading && vm.errorMessage == nil {
                heroGreeting
            } else {
                conversation
            }

            // Input pill
            inputBar
        }
        .background(Color.dinBackground)
        .sheet(isPresented: $showManualAdd) { AddTransactionSheet() }
        .toast(show: $vm.showToast, message: vm.toastMessage ?? "")
    }

    // MARK: - Hero greeting (fresh day, no messages yet)

    private var heroGreeting: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 22) {
                ClaudeSpark(size: 50)

                VStack(spacing: 12) {
                    Text(greeting)
                        .font(.system(size: 32, weight: .regular, design: .serif))
                        .foregroundColor(.dinTextPrimary)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                        .lineLimit(2)

                    Text(todayStatusLine)
                        .font(.app(14))
                        .foregroundColor(.dinTextMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
            }
            .padding(.horizontal, 28)

            Spacer()

            // Quiet suggestions, desktop-Claude style: icon + label
            HStack(spacing: 8) {
                suggestionChip("plus", "Log spends", fills: "I spent ")
                suggestionChip("chart.pie", "My budget", fills: "What's left in my budget?")
                suggestionChip("calendar", "This month", fills: "How am I doing this month?")
            }
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { inputFocused = false }
    }

    @ViewBuilder
    private func suggestionChip(_ icon: String, _ label: String, fills: String) -> some View {
        Button {
            input = fills
            inputFocused = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.dinTextMuted)
                Text(label)
                    .font(.app(12, weight: .medium))
                    .foregroundColor(.dinTextSecondary)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 9)
            .background(Color.dinSurface)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.dinBorder, lineWidth: 1))
        }
    }

    // MARK: - Conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(todayMessages) { msg in
                        MessageBubble(message: msg)
                            .id(msg.id)
                    }
                    if vm.isLoading {
                        HStack(spacing: 8) {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .scaleEffect(0.7)
                                .tint(.dinTextMuted)
                            Text("Thinking…")
                                .font(.app(13))
                                .foregroundColor(.dinTextMuted)
                            Spacer()
                        }
                        .id("loading")
                    }
                    if let err = vm.errorMessage {
                        Text(err)
                            .font(.app(11))
                            .foregroundColor(.appRed)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.appRedLight)
                            .cornerRadius(10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: todayMessages.count) { _, _ in
                if let last = todayMessages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .onChange(of: vm.isLoading) { _, loading in
                if loading {
                    withAnimation { proxy.scrollTo("loading", anchor: .bottom) }
                }
            }
            .onAppear {
                if let last = todayMessages.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Input card (Claude-style: text on top, controls below)

    private var inputBar: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Chat with Dinero", text: $input, axis: .vertical)
                .font(.app(16))
                .foregroundColor(.dinTextPrimary)
                .lineLimit(1...5)
                .focused($inputFocused)
                .onSubmit { send() }

            HStack {
                Button { showManualAdd = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.dinTextSecondary)
                        .frame(width: 36, height: 36)
                        .background(Color.dinBorderSub)
                        .clipShape(Circle())
                }

                Spacer()

                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(canSend ? .white : .dinTextMuted)
                        .frame(width: 36, height: 36)
                        .background(canSend ? Color.appGreen : Color.dinBorderSub)
                        .clipShape(Circle())
                        .animation(.easeOut(duration: 0.15), value: canSend)
                }
                .disabled(!canSend)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(Color.dinSurface)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.dinBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.05), radius: 14, y: 5)
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    private var canSend: Bool {
        !input.trimmingCharacters(in: .whitespaces).isEmpty && !vm.isLoading
    }

    // MARK: - Sending

    private func send() {
        let text = input.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, !vm.isLoading else { return }
        input = ""

        let apiKey = KeychainService.load(key: KeychainService.aiAPIKey)
                  ?? KeychainService.load(key: KeychainService.anthropicAPIKey)
                  ?? ""

        if apiKey.isEmpty {
            sendLocally(text)
        } else {
            Task {
                await vm.sendMessage(
                    userText: text,
                    messages: todayMessages,
                    transactions: transactions,
                    accounts: accounts,
                    budgets: budgets,
                    context: modelContext
                )
            }
        }
    }

    /// No API key set — still log expenses with the on-device parser so the
    /// conversation works out of the box.
    private func sendLocally(_ text: String) {
        modelContext.insert(ChatMessage(role: "user", content: text))

        if let parsed = parseQuickAdd(text) {
            let defaultAccount = accounts.first(where: { $0.isDefault }) ?? accounts.first
            let tx = Transaction(
                name: parsed.name, amount: parsed.amount, category: parsed.category,
                date: parsed.date, type: parsed.type,
                accountId: defaultAccount?.id ?? UUID()
            )
            modelContext.insert(tx)
            if let profile = profiles.first {
                updateStreak(profile: profile, context: modelContext)
            }
            let verb = parsed.type == "income" ? "earned" : "spent"
            modelContext.insert(ChatMessage(
                role: "assistant",
                content: "Logged — \(parsed.name), \(parsed.amount.inrFormatted) (\(parsed.category)). You've \(verb) it, I've filed it. Anything else?"
            ))
        } else {
            modelContext.insert(ChatMessage(
                role: "assistant",
                content: "I couldn't quite read that. Try something like \u{201C}coffee 60\u{201D} or \u{201C}salary 50000\u{201D}. For full conversations, add an API key in Profile → AI Settings."
            ))
        }
        try? modelContext.save()
    }

    // MARK: - Glance stat

    @ViewBuilder
    private func glanceStat(_ label: String, value: Double, color: Color, signed: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.app(8, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(.dinTextMuted)
            Text((signed && value > 0 ? "+" : "") + value.inrFormatted)
                .font(.app(14, weight: .semibold))
                .foregroundColor(color)
                .contentTransition(.numericText())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Claude-style spark — a hand-drawn-feeling asterisk of irregular
/// terracotta rays.
struct ClaudeSpark: View {
    var size: CGFloat = 46
    var color: Color = Color(hex: "#D97757")

    var body: some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
            let rays = 11
            for i in 0..<rays {
                let angle = Double(i) / Double(rays) * 2 * .pi
                let outer = sz.width / 2
                let inner = sz.width * 0.10
                let width = sz.width * 0.06

                var path = Path()
                path.addRoundedRect(
                    in: CGRect(x: -width / 2, y: -outer, width: width, height: outer - inner),
                    cornerSize: CGSize(width: width / 2, height: width / 2)
                )
                let transform = CGAffineTransform(translationX: center.x, y: center.y)
                    .rotated(by: angle)
                ctx.fill(path.applying(transform), with: .color(color))
            }
        }
        .frame(width: size, height: size)
    }
}
