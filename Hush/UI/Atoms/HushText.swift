import SwiftUI

/// Styled text wrapper with semantic variants.
struct HushText: View {
    enum Style {
        case title, heading, body, caption
    }

    let text: String
    var style: Style = .body
    var color: Color?

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(resolvedColor)
    }

    private var font: Font {
        switch style {
        case .title: HushTypography.title
        case .heading: HushTypography.heading
        case .body: HushTypography.body
        case .caption: HushTypography.caption
        }
    }

    private var resolvedColor: Color {
        if let color { return color }
        switch style {
        case .title, .heading, .body: return HushColors.textPrimary
        case .caption: return HushColors.textSecondary
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        HushText(text: "Title Style", style: .title)
        HushText(text: "Heading Style", style: .heading)
        HushText(text: "Body Style", style: .body)
        HushText(text: "Caption Style", style: .caption)
        HushText(text: "Custom Color", style: .body, color: HushColors.sage)
    }
    .padding()
}
