import SwiftUI

/// Tappable pill button for quick timer presets.
struct PresetChip: View {
    let label: String
    var isSelected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: {
            HushHaptics.tap()
            action()
        }) {
            Text(label)
                .font(HushTypography.caption)
                .foregroundStyle(isSelected ? .white : HushColors.sage)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? HushColors.sage : .clear)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(HushColors.sage, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    HStack {
        PresetChip(label: "Classic", isSelected: true) {}
        PresetChip(label: "Deep Work") {}
        PresetChip(label: "Sprint") {}
    }
    .padding()
}
