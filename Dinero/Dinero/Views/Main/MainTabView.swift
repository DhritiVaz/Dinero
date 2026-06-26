import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var transactions: [Transaction]
    @Query private var accounts: [Account]
    @Query private var profiles: [UserProfile]

    @State private var selectedTab: AppTab = .home
    @State private var showProfile   = false
    @State private var showQuickAdd  = false
    @State private var showManualAdd = false
    @State private var showToast     = false
    @State private var toastMsg      = ""

    var body: some View {
        ZStack(alignment: .leading) {

            // Background fills status bar area too
            Color.dinBackground.ignoresSafeArea()

            // ── Main layout ──────────────────────────────────
            VStack(spacing: 0) {

                // Nav bar — wordmark + profile
                HStack(spacing: 12) {
                    HStack(spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.appGreen)
                                .frame(width: 22, height: 22)
                            Text("₹")
                                .font(.app(12, weight: .bold))
                                .foregroundColor(.white)
                        }
                        Text("dinero")
                            .font(.app(16, weight: .bold))
                            .tracking(-0.4)
                            .foregroundColor(.dinTextPrimary)
                    }

                    Spacer()

                    Button { showProfile = true } label: {
                        if let profile = profiles.first, !profile.displayName.isEmpty {
                            Text(String(profile.displayName.prefix(1)).uppercased())
                                .font(.app(14, weight: .semibold))
                                .foregroundColor(.dinTextSecondary)
                                .frame(width: 34, height: 34)
                                .background(Color.dinBorderSub)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.dinBorder, lineWidth: 1))
                        } else {
                            Image(systemName: "person.circle")
                                .font(.system(size: 28, weight: .light))
                                .foregroundColor(.dinTextSecondary)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .overlay(Divider(), alignment: .bottom)

                // Paging tab content — swipe or use the tab bar
                TabView(selection: $selectedTab) {
                    AIHomeView(
                        onOpenOverview: { withAnimation(.snappy(duration: 0.25)) { selectedTab = .overview } }
                    ).tag(AppTab.home)
                    OverviewView(
                        onQuickAdd: { openQuickAdd() },
                        onSeeAll: { withAnimation(.snappy(duration: 0.25)) { selectedTab = .expenses } }
                    ).tag(AppTab.overview)
                    ExpensesView().tag(AppTab.expenses)
                    IncomeView().tag(AppTab.income)
                    BudgetView().tag(AppTab.budget)
                    ReportsView().tag(AppTab.reports)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                CustomTabBar(selected: $selectedTab)
            }

            // ── FAB — floats above the tab bar (hidden where the
            //    screen already has its own add affordance) ────
            if selectedTab != .home && selectedTab != .overview {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button { openQuickAdd() } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 56, height: 56)
                                .background(Color.appGreen)
                                .clipShape(Circle())
                                .shadow(color: Color.appGreen.opacity(0.35), radius: 14, y: 6)
                        }
                        .padding(.trailing, 18)
                        .padding(.bottom, 70)
                    }
                }
            }

            // ── Quick Add popup overlay ───────────────────────
            if showQuickAdd {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture { closeQuickAdd() }
                    .transition(.opacity)
                    .zIndex(10)

                VStack(spacing: 0) {
                    Spacer().frame(height: 80)
                    QuickAddPopup(
                        onAdd: { text in
                            closeQuickAdd()
                            handleQuickAdd(text)
                        },
                        onManual: {
                            closeQuickAdd()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                showManualAdd = true
                            }
                        },
                        onDismiss: closeQuickAdd
                    )
                    Spacer()
                }
                .ignoresSafeArea(.keyboard)
                .transition(.scale(scale: 0.93, anchor: .top).combined(with: .opacity))
                .zIndex(11)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.82), value: showQuickAdd)
        .toast(show: $showToast, message: toastMsg)
        .sheet(isPresented: $showProfile) { ProfileView() }
        .sheet(isPresented: $showManualAdd) { AddTransactionSheet() }
        .onAppear { ensureDefaultAccount() }
    }

    // MARK: - Helpers

    private func openQuickAdd() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { showQuickAdd = true }
    }

    private func closeQuickAdd() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { showQuickAdd = false }
    }

    private func handleQuickAdd(_ input: String) {
        if let parsed = parseQuickAdd(input) {
            let defaultAccount = accounts.first(where: { $0.isDefault }) ?? accounts.first
            let tx = Transaction(
                name: parsed.name,
                amount: parsed.amount,
                category: parsed.category,
                date: parsed.date,
                type: parsed.type,
                accountId: defaultAccount?.id ?? UUID()
            )
            modelContext.insert(tx)
            try? modelContext.save()
            if let profile = profiles.first {
                updateStreak(profile: profile, context: modelContext)
            }
            showToastMessage("\(parsed.name) \(parsed.amount.inrFormatted) added")
        } else {
            showToastMessage("Try: \"lunch 80\" or \"salary 50000\"")
        }
    }

    private func showToastMessage(_ msg: String) {
        toastMsg  = msg
        showToast = true
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            showToast = false
        }
    }

    private func ensureDefaultAccount() {
        if accounts.isEmpty {
            let defaultAccount = Account(name: "Cash", startingBalance: 0, isDefault: true)
            modelContext.insert(defaultAccount)
            try? modelContext.save()
        }
    }
}
