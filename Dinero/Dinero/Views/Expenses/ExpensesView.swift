import SwiftUI
import SwiftData

struct ExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<Transaction> { $0.type == "expense" },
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
                    Text("Expenses")
                        .font(.app(22, weight: .semibold))
                        .tracking(-0.6)
                        .foregroundColor(.dinTextPrimary)
                    Text("\(monthTotal.inrFormatted) spent this month")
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
                    TextField("Search transactions...", text: $vm.searchText)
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

            // Transaction list — fills remaining page space, list scrolls internally
            if filtered.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundColor(.dinBorder)
                    Text(vm.searchText.isEmpty && !vm.hasActiveFilters
                         ? "No transactions yet"
                         : "No matching transactions")
                        .font(.app(15, weight: .semibold))
                        .foregroundColor(.dinTextSecondary)
                    Text(vm.searchText.isEmpty && !vm.hasActiveFilters
                         ? "Tap + to add your first transaction"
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

// MARK: - FilterSheet

struct FilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    var vm: TransactionViewModel
    let accounts: [Account]

    @State private var localCategories: Set<String> = []
    @State private var localStart: Date? = nil
    @State private var localEnd:   Date? = nil
    @State private var useStart = false
    @State private var useEnd   = false

    private let allCategories = expenseCategories + incomeCategories

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CATEGORIES")
                            .font(.app(9, weight: .semibold)).tracking(0.8).foregroundColor(.dinTextMuted)
                        FlowLayout(spacing: 8) {
                            ForEach(allCategories, id: \.self) { cat in
                                Button {
                                    if localCategories.contains(cat) { localCategories.remove(cat) }
                                    else { localCategories.insert(cat) }
                                } label: {
                                    Text(cat)
                                        .font(.app(11, weight: .medium))
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(localCategories.contains(cat) ? Color.appGreen : Color.dinSurface)
                                        .foregroundColor(localCategories.contains(cat) ? .white : .dinTextSecondary)
                                        .cornerRadius(5)
                                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(
                                            localCategories.contains(cat) ? Color.appGreen : Color.dinBorder))
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("DATE RANGE")
                            .font(.app(9, weight: .semibold)).tracking(0.8).foregroundColor(.dinTextMuted)
                        Toggle(isOn: $useStart) { Text("From").font(.app(13)) }
                        if useStart {
                            DatePicker("From", selection: Binding(get: { localStart ?? Date() }, set: { localStart = $0 }), displayedComponents: .date)
                                .labelsHidden().datePickerStyle(.compact)
                        }
                        Toggle(isOn: $useEnd) { Text("To").font(.app(13)) }
                        if useEnd {
                            DatePicker("To", selection: Binding(get: { localEnd ?? Date() }, set: { localEnd = $0 }), displayedComponents: .date)
                                .labelsHidden().datePickerStyle(.compact)
                        }
                    }

                    Button("Clear All Filters") {
                        localCategories = []; localStart = nil; localEnd = nil
                        useStart = false; useEnd = false
                    }
                    .font(.app(13)).foregroundColor(.appRed)
                }
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.dinBackground)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.font(.app(14)).foregroundColor(.appGreen)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        vm.selectedCategories = localCategories
                        vm.filterStartDate = useStart ? localStart : nil
                        vm.filterEndDate   = useEnd   ? localEnd   : nil
                        dismiss()
                    }
                    .font(.app(14, weight: .semibold)).foregroundColor(.appGreen)
                }
            }
            .onAppear {
                localCategories = vm.selectedCategories
                localStart = vm.filterStartDate; localEnd = vm.filterEndDate
                useStart = vm.filterStartDate != nil; useEnd = vm.filterEndDate != nil
            }
        }
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxY: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 { y += rowH + spacing; x = 0; rowH = 0 }
            x += size.width + spacing; rowH = max(rowH, size.height); maxY = max(maxY, y + rowH)
        }
        return CGSize(width: width, height: maxY)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX { y += rowH + spacing; x = bounds.minX; rowH = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing; rowH = max(rowH, size.height)
        }
    }
}
