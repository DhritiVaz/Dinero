import SwiftUI

struct CategoryPill: View {
    let category: String
    var compact: Bool = false

    var body: some View {
        let style = categoryStyle(category)
        Text(category.uppercased())
            .font(.app(compact ? 8 : 9, weight: .semibold))
            .tracking(0.4)
            .lineLimit(1)
            .padding(.horizontal, compact ? 5 : 7)
            .padding(.vertical, 2)
            .background(style.background)
            .foregroundColor(style.text)
            .cornerRadius(4)
    }
}
