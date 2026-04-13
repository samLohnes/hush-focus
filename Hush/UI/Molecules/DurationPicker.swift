import SwiftUI

/// Label + stepper for a single duration value.
struct DurationPicker: View {
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...120
    var unit: String = "min"

    var body: some View {
        Stepper(value: $value, in: range) {
            HStack {
                Text(label)
                    .font(HushTypography.body)
                Spacer()
                Text("\(value) \(unit)")
                    .font(HushTypography.body)
                    .foregroundStyle(HushColors.textSecondary)
                    .monospacedDigit()
            }
        }
    }
}
