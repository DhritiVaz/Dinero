import SwiftUI

struct EmptyStateView: View {
    var icon: String = "tray"
    var title: String
    var hint: String = ""

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 36, weight: .light))
                .foregroundColor(.dinTextMuted)

            Text(title)
                .font(.app(14, weight: .medium))
                .foregroundColor(.dinTextPrimary)
                .multilineTextAlignment(.center)

            if !hint.isEmpty {
                Text(hint)
                    .font(.app(12))
                    .foregroundColor(.dinTextMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}
