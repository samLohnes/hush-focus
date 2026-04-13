import SwiftUI

/// Styled button with primary, secondary, and destructive variants.
struct HushButton: View {
    enum Variant {
        case primary, secondary, destructive
    }

    let label: String
    var variant: Variant = .primary
    var fullWidth: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: {
            HushHaptics.tap()
            action()
        }) {
            Text(label)
                .font(HushTypography.button)
                .foregroundStyle(foregroundColor)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .padding(.vertical, 14)
                .padding(.horizontal, HushSpacing.lg)
                .background(backgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: HushSpacing.buttonRadius))
        }
        .buttonStyle(.plain)
    }

    private var foregroundColor: Color {
        switch variant {
        case .primary: .white
        case .secondary: HushColors.sage
        case .destructive: .white
        }
    }

    private var backgroundColor: Color {
        switch variant {
        case .primary: HushColors.sage
        case .secondary: HushColors.sage.opacity(0.12)
        case .destructive: HushColors.coral
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        HushButton(label: "Start Focus", variant: .primary, fullWidth: true) {}
        HushButton(label: "Stop Session", variant: .secondary) {}
        HushButton(label: "End Session", variant: .destructive) {}
    }
    .padding()
}
