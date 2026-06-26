import SwiftUI

struct QuickAddPopup: View {
    var onAdd: (String) -> Void
    var onManual: () -> Void
    var onDismiss: () -> Void

    @State private var input = ""
    @FocusState private var focused: Bool

    private let suggestions = ["lunch", "coffee", "uber", "groceries", "salary", "rent"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Title row
            HStack {
                Text("Quick Add")
                    .font(.app(18, weight: .semibold))
                    .foregroundColor(.dinTextPrimary)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.dinTextMuted)
                        .frame(width: 30, height: 30)
                        .background(Color.dinBorderSub)
                        .clipShape(Circle())
                }
            }
            .padding(.bottom, 4)

            Text("Type naturally — \"lunch 80\" or \"salary 85000\"")
                .font(.app(12))
                .foregroundColor(.dinTextMuted)
                .padding(.bottom, 16)

            // Input field
            HStack(spacing: 10) {
                TextField("e.g. \"coffee 60 yesterday\"", text: $input)
                    .font(.app(15))
                    .foregroundColor(.dinTextPrimary)
                    .focused($focused)
                    .onSubmit { submit() }

                Button(action: submit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(
                            input.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.dinBorder : Color.appGreen
                        )
                }
                .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Color.dinBackground)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder))
            .padding(.bottom, 14)

            // Suggestion chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { s in
                        Button {
                            input = s + " "
                            focused = true
                        } label: {
                            Text(s)
                                .font(.app(12))
                                .foregroundColor(.dinTextSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.dinBackground)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dinBorder))
                        }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .padding(.bottom, 14)

            Divider()

            // Manual entry
            Button {
                onDismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onManual() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13))
                        .foregroundColor(.appGreen)
                    Text("Manual entry")
                        .font(.app(13, weight: .medium))
                        .foregroundColor(.appGreen)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
        }
        .padding(20)
        .background(Color.dinSurface)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.22), radius: 32, x: 0, y: 12)
        .padding(.horizontal, 20)
        .onAppear {
            DispatchQueue.main.async { focused = true }
        }
    }

    private func submit() {
        let text = input.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        input = ""
        focused = false
        onAdd(text)
    }
}
