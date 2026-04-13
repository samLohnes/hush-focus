import SwiftUI

/// Horizontal row of PresetChip atoms for quick timer configuration.
struct PresetBar: View {
    /// Currently selected preset name, or nil if custom.
    var selectedPreset: String?
    /// Called with (work, shortBreak, longBreak, cycles) in minutes/count.
    let onSelect: (Int, Int, Int, Int) -> Void

    private let presets: [(name: String, work: Int, shortBreak: Int, longBreak: Int, cycles: Int)] = [
        ("Classic", 25, 5, 15, 4),
        ("Deep Work", 50, 10, 20, 3),
        ("Sprint", 15, 3, 10, 6),
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: HushSpacing.sm) {
                ForEach(presets, id: \.name) { preset in
                    PresetChip(
                        label: preset.name,
                        isSelected: selectedPreset == preset.name
                    ) {
                        onSelect(preset.work, preset.shortBreak, preset.longBreak, preset.cycles)
                    }
                }
            }
        }
    }
}
