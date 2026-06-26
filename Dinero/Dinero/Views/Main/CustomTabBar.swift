import SwiftUI

struct CustomTabBar: View {
    @Binding var selected: AppTab

    private static let items: [(tab: AppTab, icon: String)] = [
        (.home,     "sparkles"),
        (.overview, "square.grid.2x2.fill"),
        (.expenses, "arrow.up.circle.fill"),
        (.income,   "arrow.down.circle.fill"),
        (.budget,   "chart.pie.fill"),
        (.reports,  "chart.bar.fill")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                ForEach(Self.items, id: \.tab) { item in
                    tabItem(item.tab, icon: item.icon)
                }
            }
            .padding(.top, 7)
            .padding(.bottom, 2)
            .background(Color.dinSurface)
        }
        .background(Color.dinSurface)
    }

    @ViewBuilder
    private func tabItem(_ tab: AppTab, icon: String) -> some View {
        let isSelected = selected == tab
        Button {
            withAnimation(.snappy(duration: 0.25)) { selected = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 19))
                    .foregroundColor(isSelected ? .appGreen : .dinTextMuted)
                    .symbolEffect(.bounce, value: isSelected)
                Text(tab.rawValue)
                    .font(.app(9, weight: isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? .appGreen : .dinTextMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
