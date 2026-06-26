import SwiftUI
import SwiftData

@Observable
class TransactionViewModel {
    var searchText: String = ""
    var selectedCategories: Set<String> = []
    var filterStartDate: Date? = nil
    var filterEndDate: Date? = nil
    var filterAccountId: UUID? = nil

    func filtered(_ transactions: [Transaction]) -> [Transaction] {
        var result = transactions.sorted { $0.date > $1.date }

        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        if !selectedCategories.isEmpty {
            result = result.filter { selectedCategories.contains($0.category) }
        }
        if let start = filterStartDate {
            result = result.filter { $0.date >= start }
        }
        if let end = filterEndDate {
            let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: end) ?? end
            result = result.filter { $0.date < endOfDay }
        }
        if let accountId = filterAccountId {
            result = result.filter { $0.accountId == accountId }
        }
        return result
    }

    func clearFilters() {
        searchText = ""
        selectedCategories = []
        filterStartDate = nil
        filterEndDate = nil
        filterAccountId = nil
    }

    var hasActiveFilters: Bool {
        !selectedCategories.isEmpty || filterStartDate != nil || filterEndDate != nil || filterAccountId != nil
    }
}

func updateStreak(profile: UserProfile, context: ModelContext) {
    let today = Calendar.current.startOfDay(for: Date())
    if let last = profile.lastLogDate {
        let lastDay = Calendar.current.startOfDay(for: last)
        let diff = Calendar.current.dateComponents([.day], from: lastDay, to: today).day ?? 0
        if diff == 0   { return }
        else if diff == 1 { profile.logStreak += 1 }
        else              { profile.logStreak = 1  }
    } else {
        profile.logStreak = 1
    }
    profile.lastLogDate = today
    try? context.save()
}
