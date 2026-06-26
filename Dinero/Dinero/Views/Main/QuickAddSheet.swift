import SwiftUI

struct QuickAddSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onSubmit: (String) -> Void
    var onManual: () -> Void

    @State private var input = ""
    @FocusState private var focused: Bool

    private let suggestions = ["lunch", "coffee", "uber", "groceries", "salary"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Handle
            Capsule()
                .fill(Color.dinBorder)
                .frame(width: 36, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
                .padding(.bottom, 18)

            // Title
            HStack {
                Text("Quick Add")
                    .font(.app(18, weight: .semibold))
                    .foregroundColor(.dinTextPrimary)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.dinTextMuted)
                        .frame(width: 28, height: 28)
                        .background(Color.dinBorderSub)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 20)

            // Hint
            Text("Type naturally — \"lunch 80 today\" or \"salary 85000\"")
                .font(.app(12))
                .foregroundColor(.dinTextMuted)
                .padding(.horizontal, 20)
                .padding(.top, 4)

            // Input field
            HStack(spacing: 10) {
                TextField("e.g. \"coffee 60 yesterday\"", text: $input)
                    .font(.app(15))
                    .foregroundColor(.dinTextPrimary)
                    .focused($focused)
                    .onSubmit { submit() }

                Button(action: submit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 30))
                        .foregroundColor(input.trimmingCharacters(in: .whitespaces).isEmpty
                                         ? Color.dinBorder : Color.appGreen)
                }
                .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.dinSurface)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dinBorder))
            .padding(.horizontal, 20)
            .padding(.top, 16)

            // Quick suggestion chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { s in
                        Button { input = s + " " } label: {
                            Text(s)
                                .font(.app(12))
                                .foregroundColor(.dinTextSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.dinSurface)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dinBorder))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 2)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .padding(.top, 12)

            Divider()
                .padding(.horizontal, 20)
                .padding(.top, 16)

            // Manual entry link
            Button(action: {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onManual() }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13))
                        .foregroundColor(.appGreen)
                    Text("Manual entry")
                        .font(.app(13, weight: .medium))
                        .foregroundColor(.appGreen)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .padding(.horizontal, 20)
        }
        .background(Color.dinBackground)
        .onAppear {
            // Delay so the sheet finishes its open animation before the keyboard appears
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                focused = true
            }
        }
    }

    private func submit() {
        let text = input.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        onSubmit(text)
        dismiss()
    }
}
