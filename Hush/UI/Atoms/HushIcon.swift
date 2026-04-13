import SwiftUI

/// SF Symbol wrapper with consistent sizing and color.
struct HushIcon: View {
    enum Size {
        case small, medium, large

        var points: CGFloat {
            switch self {
            case .small: 16
            case .medium: 20
            case .large: 28
            }
        }
    }

    let systemName: String
    var size: Size = .medium
    var color: Color = HushColors.textSecondary

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size.points))
            .foregroundStyle(color)
    }
}

#Preview {
    HStack(spacing: 20) {
        HushIcon(systemName: "clock.fill", size: .small)
        HushIcon(systemName: "clock.fill", size: .medium)
        HushIcon(systemName: "clock.fill", size: .large)
        HushIcon(systemName: "clock.fill", size: .large, color: HushColors.sage)
    }
    .padding()
}
