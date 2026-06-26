import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home      = "Home"
    case overview  = "Overview"
    case expenses  = "Expenses"
    case income    = "Income"
    case budget    = "Budget"
    case reports   = "Reports"
    var id: String { rawValue }
}

struct TabStrip: View {
    @Binding var selected: AppTab
    var counts: [AppTab: Int] = [:]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    TabStripItem(
                        tab: tab,
                        isSelected: selected == tab,
                        count: counts[tab],
                        onTap: { withAnimation(.easeInOut(duration: 0.15)) { selected = tab } }
                    )
                }
            }
        }
        .background(Color.dinSurface)
        .overlay(Divider(), alignment: .bottom)
    }
}

struct TabStripItem: View {
    let tab: AppTab
    let isSelected: Bool
    let count: Int?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                HStack(spacing: 5) {
                    Text(tab.rawValue)
                        .font(.app(12, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? .dinTextPrimary : .dinTextMuted)

                    if let count, count > 0 {
                        Text("\(count)")
                            .font(.app(9, weight: .semibold))
                            .foregroundColor(.dinTextMuted)
                            .frame(minWidth: 16, minHeight: 16)
                            .background(Color.dinBorderSub)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Rectangle()
                    .fill(isSelected ? Color.appGreen : Color.clear)
                    .frame(height: 2)
            }
        }
        .buttonStyle(.plain)
    }
}
