import SwiftUI

/// Small circular icon button styled to match the app palette.
struct HushCircleButton: View {
    let systemName: String
    var enabled: Bool = true
    var size: CGFloat = 32
    let action: () -> Void

    var body: some View {
        Button {
            HushHaptics.tap()
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(enabled ? HushColors.sage : HushColors.sage.opacity(0.3))
                .frame(width: size, height: size)
                .background(HushColors.sage.opacity(enabled ? 0.12 : 0.04))
                .clipShape(Circle())
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(!enabled)
    }
}

#Preview {
    HStack(spacing: 16) {
        HushCircleButton(systemName: "minus") {}
        HushCircleButton(systemName: "plus") {}
        HushCircleButton(systemName: "plus", enabled: false) {}
    }
    .padding()
}
