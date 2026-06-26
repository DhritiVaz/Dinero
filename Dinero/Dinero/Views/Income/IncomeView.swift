import SwiftUI
import SwiftData

struct IncomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<Transaction> { $0.type == "income" },
        sort: \Transaction.date, order: .reverse
    ) private var allTransactions: [Transaction]
    @Query private var accounts: [Account]

    @State private var vm = TransactionViewModel()
    @State private var showFilterSheet = false
    @State private var editingTx: Transaction? = nil
    @State private var actionTx: Transaction? = nil
    @State private var deletingTx: Transaction? = nil
    @State private var showDeleteAlert = false

    private var filtered: [Transaction] { vm.filtered(allTransactions) }

    private var monthTotal: Double {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        return allTransactions.filter { $0.date >= start }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        VStack(spacing: 0) {

            // Header
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Income")
                        .font(.app(22, weight: .semibold))
                        .tracking(-0.6)
                        .foregroundColor(.dinTextPrimary)
                    Text("\(monthTotal.inrFormatted) earned this month")
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)

            // Search + filter bar
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundColor(.dinTextMuted)
                    TextField("Search income...", text: $vm.searchText)
                        .font(.app(12))
                        .foregroundColor(.dinTextPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.dinSurface)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.dinBorder))

                Button { showFilterSheet = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "line.3.horizontal.decrease")
                            .font(.system(size: 12))
                        Text("Filter")
                            .font(.app(11, weight: .medium))
                    }
                    .foregroundColor(vm.hasActiveFilters ? .appGreen : .dinTextSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.dinSurface)
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(
                        vm.hasActiveFilters ? Color.appGreen : Color.dinBorder
                    ))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            Divider()

            if filtered.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: 36))
                        .foregroundColor(.dinBorder)
                    Text(vm.searchText.isEmpty && !vm.hasActiveFilters
                         ? "No income recorded"
                         : "No matching transactions")
                        .font(.app(15, weight: .semibold))
                        .foregroundColor(.dinTextSecondary)
                    Text(vm.searchText.isEmpty && !vm.hasActiveFilters
                         ? "Tap + to log your first income"
                         : "Try adjusting your search or filters")
                        .font(.app(12))
                        .foregroundColor(.dinTextMuted)
                }
                Spacer()
            } else {
                List {
                    ForEach(filtered) { tx in
                        Button { actionTx = tx } label: {
                            TransactionRow(transaction: tx)
                        }
                        .buttonStyle(.plain)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deletingTx = tx
                                showDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button { editingTx = tx } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(.appGreen)
                        }
                    }
                    Color.clear
                        .frame(height: 80)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                .background(Color.dinBackground)
            }
        }
        .frame(maxHeight: .infinity)
        .background(Color.dinBackground)
        .confirmationDialog(
            actionTx?.name ?? "",
            isPresented: Binding(get: { actionTx != nil }, set: { if !$0 { actionTx = nil } }),
            titleVisibility: .visible
        ) {
            Button("Edit") { editingTx = actionTx; actionTx = nil }
            Button("Delete", role: .destructive) { deletingTx = actionTx; actionTx = nil; showDeleteAlert = true }
            Button("Cancel", role: .cancel) { actionTx = nil }
        }
        .sheet(item: $editingTx) { tx in AddTransactionSheet(editingTransaction: tx) }
        .sheet(isPresented: $showFilterSheet) { FilterSheet(vm: vm, accounts: accounts) }
        .alert("Delete Transaction?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let tx = deletingTx {
                    modelContext.delete(tx)
                    try? modelContext.save()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }
}
