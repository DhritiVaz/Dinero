import SwiftUI

struct QuickAddBar: View {
    @State private var input = ""
    var onSubmit: (String) -> Void
    var onAITap: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            TextField(#"e.g. "lunch 80 today""#, text: $input)
                .font(.app(13))
                .foregroundColor(.dinTextSecondary)
                .onSubmit { submitInput() }

            Button(action: onAITap) {
                Image(systemName: "sparkles")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.appGreen)
                    .frame(width: 34, height: 34)
                    .background(Color.appGreen.opacity(0.1))
                    .cornerRadius(8)
            }

            Button(action: submitInput) {
                Text("Add")
                    .font(.app(12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(input.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.appGreen.opacity(0.35)
                                : Color.appGreen)
                    .cornerRadius(7)
            }
            .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.dinSurface)
        .overlay(Divider(), alignment: .top)
    }

    private func submitInput() {
        let text = input.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        onSubmit(text)
        input = ""
    }
}
