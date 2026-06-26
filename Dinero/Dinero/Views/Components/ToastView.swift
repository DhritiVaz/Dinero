import SwiftUI

struct ToastView: View {
    let message: String
    let show: Bool

    var body: some View {
        VStack {
            HStack {
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Text(message)
                        .font(.app(12, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.appGreen)
                .cornerRadius(20)
                .shadow(color: Color.appGreen.opacity(0.45), radius: 10, y: 4)
                .offset(y: show ? 0 : -80)
                .animation(.spring(response: 0.38, dampingFraction: 0.72), value: show)
            }
            .padding(.trailing, 16)

            Spacer()
        }
        .padding(.top, 10)
    }
}

struct ToastModifier: ViewModifier {
    @Binding var show: Bool
    let message: String

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content
            if show {
                ToastView(message: message, show: show)
                    .zIndex(999)
            }
        }
    }
}

extension View {
    func toast(show: Binding<Bool>, message: String) -> some View {
        modifier(ToastModifier(show: show, message: message))
    }
}
