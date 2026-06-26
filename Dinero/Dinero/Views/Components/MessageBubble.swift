import SwiftUI

struct MessageBubble: View {
    let message: ChatMessage

    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if isUser {
                Spacer(minLength: 56)
                Text(message.content)
                    .font(.app(15))
                    .foregroundColor(.dinTextPrimary)
                    .lineSpacing(3)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .background(Color.dinBorderSub)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            } else {
                // Assistant replies float on the background, Claude-style
                Text(message.content)
                    .font(.app(15))
                    .foregroundColor(.dinTextPrimary)
                    .lineSpacing(5)
                Spacer(minLength: 40)
            }
        }
    }
}
