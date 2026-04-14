import SwiftUI

/// Label + custom +/- buttons with tappable value for direct numeric input.
struct DurationPicker: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...120
    var unit: String = "min"

    @State private var isEditing = false
    @State private var editText = ""
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack {
            Text(label)
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textPrimary)

            Spacer()

            HushCircleButton(systemName: "minus", enabled: !isEditing && value > range.lowerBound) {
                value = max(value - 1, range.lowerBound)
            }

            if isEditing {
                HStack(spacing: 2) {
                    TextField("", text: $editText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.sage)
                        .monospacedDigit()
                        .frame(width: 40)
                        .focused($fieldFocused)
                        .onAppear { fieldFocused = true }

                    Text(unit)
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.textSecondary)
                }
                .frame(minWidth: 50)
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(HushColors.sage.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Button {
                    editText = "\(value)"
                    isEditing = true
                } label: {
                    Text("\(value) \(unit)")
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.sage)
                        .monospacedDigit()
                        .frame(minWidth: 50)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 8)
                        .background(HushColors.sage.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }

            HushCircleButton(systemName: "plus", enabled: !isEditing && value < range.upperBound) {
                value = min(value + 1, range.upperBound)
            }
        }
        .toolbar {
            if isEditing {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { commitEdit() }
                        .font(HushTypography.button)
                        .foregroundStyle(HushColors.sage)
                }
            }
        }
    }

    private func commitEdit() {
        if let parsed = Int(editText), range.contains(parsed) {
            value = parsed
        } else if let parsed = Int(editText) {
            value = min(max(parsed, range.lowerBound), range.upperBound)
        }
        isEditing = false
        fieldFocused = false
    }
}
