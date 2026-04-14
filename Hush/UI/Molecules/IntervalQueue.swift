import SwiftUI

/// Visual queue showing the sequence of intervals in a session.
/// Current interval is highlighted, completed intervals are grayed out.
/// In idle state, the first interval is lightly highlighted.
struct IntervalQueue: View {
    let totalCycles: Int
    /// Current position in the queue (0-based). Nil when idle.
    var currentIndex: Int?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(intervals.enumerated()), id: \.offset) { index, interval in
                        card(interval, at: index)
                            .id(index)
                    }
                }
                .padding(.horizontal, HushSpacing.md)
            }
            .onChange(of: currentIndex) { _, newIndex in
                if let newIndex {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        proxy.scrollTo(newIndex, anchor: .center)
                    }
                }
            }
        }
    }

    private func card(_ interval: Interval, at index: Int) -> some View {
        let state = chipState(at: index)
        let accentColor = interval.isWork ? HushColors.sage : HushColors.teal

        return VStack(spacing: HushSpacing.xs) {
            Text(interval.label)
                .font(.system(size: 14, weight: state == .current ? .bold : .semibold, design: .rounded))
            Text(interval.sublabel)
                .font(.system(size: 11, weight: .regular, design: .rounded))
        }
        .foregroundStyle(foreground(state: state, accent: accentColor))
        .frame(minWidth: 70)
        .padding(.horizontal, HushSpacing.md)
        .padding(.vertical, HushSpacing.sm + 2)
        .background(background(state: state, accent: accentColor))
        .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
        .animation(.easeInOut(duration: 0.3), value: currentIndex)
    }

    // MARK: - State

    private enum ChipState {
        case completed, current, idleFirst, upcoming
    }

    private func chipState(at index: Int) -> ChipState {
        guard let currentIndex else {
            return index == 0 ? .idleFirst : .upcoming
        }
        if index < currentIndex { return .completed }
        if index == currentIndex { return .current }
        return .upcoming
    }

    // MARK: - Colors

    private func foreground(state: ChipState, accent: Color) -> Color {
        switch state {
        case .current: .white
        case .completed: HushColors.textSecondary.opacity(0.5)
        case .idleFirst: accent
        case .upcoming: accent
        }
    }

    private func background(state: ChipState, accent: Color) -> Color {
        switch state {
        case .current: accent
        case .completed: HushColors.textSecondary.opacity(0.1)
        case .idleFirst: accent.opacity(0.2)
        case .upcoming: accent.opacity(0.08)
        }
    }

    // MARK: - Interval Sequence

    private var intervals: [Interval] {
        var result: [Interval] = []
        for i in 1...totalCycles {
            result.append(Interval(
                label: "Work \(i)",
                sublabel: "Focus",
                isWork: true
            ))
            if i < totalCycles {
                result.append(Interval(
                    label: "Break",
                    sublabel: "Short",
                    isWork: false
                ))
            } else {
                result.append(Interval(
                    label: "Break",
                    sublabel: "Long",
                    isWork: false
                ))
            }
        }
        return result
    }
}

private struct Interval {
    let label: String
    let sublabel: String
    let isWork: Bool
}

#Preview("Idle") {
    IntervalQueue(totalCycles: 4, currentIndex: nil)
        .padding()
}

#Preview("W1 Active") {
    IntervalQueue(totalCycles: 4, currentIndex: 0)
        .padding()
}

#Preview("Mid Session") {
    IntervalQueue(totalCycles: 4, currentIndex: 4)
        .padding()
}

#Preview("10 Cycles") {
    IntervalQueue(totalCycles: 10, currentIndex: 5)
        .padding()
}
