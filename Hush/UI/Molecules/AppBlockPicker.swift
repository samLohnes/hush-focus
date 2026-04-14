import SwiftUI
import FamilyControls

/// Self-contained app selection component with FamilyActivityPicker,
/// selection summary, and self-shielding warning.
struct AppBlockPicker: View {
    @Binding var selection: FamilyActivitySelection
    @State private var showPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: HushSpacing.sm) {
            Button {
                showPicker = true
            } label: {
                HStack {
                    Text("Select Apps")
                        .font(HushTypography.body)
                    Spacer()
                    Text(summary)
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary)
                }
            }
            .familyActivityPicker(isPresented: $showPicker, selection: $selection)

            Text("Do not select Hush — this could prevent you from managing sessions.")
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.coral)
        }
    }

    private var summary: String {
        let count = selection.applicationTokens.count + selection.categoryTokens.count
        if count == 0 { return "None" }
        return "\(count) selected"
    }
}
