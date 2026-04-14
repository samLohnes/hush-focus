import SwiftUI
import Charts

/// The complete Stats tab with time range selector, summary cards, chart, and session list.
struct StatsView: View {
    let dataManager: DataManager

    @State private var selectedRange: DateRange = .thisWeek
    @State private var stats = SessionStats(
        totalFocusSeconds: 0, sessionsCompleted: 0,
        sessionsAbandoned: 0, overrideCount: 0, totalWorkIntervals: 0
    )
    @State private var dailyData: [DailyFocusData] = []
    @State private var selectedDate: Date?
    @State private var selectedSessions: [FocusSession] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HushSpacing.md) {
                    rangePicker

                    if stats.totalFocusSeconds == 0 && stats.sessionsCompleted == 0 && stats.sessionsAbandoned == 0 {
                        emptyState
                    } else {
                        StatCardGrid(stats: stats)
                        chartSection
                        if selectedDate != nil {
                            sessionList
                        }
                    }
                }
                .padding(.horizontal, HushSpacing.md)
                .padding(.top, HushSpacing.sm)
            }
            .background(HushColors.background)
            .navigationTitle("Stats")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: selectedRange) {
            await loadStats()
        }
    }

    // MARK: - Range Picker

    private var rangePicker: some View {
        Picker("Time Range", selection: $selectedRange) {
            Text("Today").tag(DateRange.today)
            Text("This Week").tag(DateRange.thisWeek)
            Text("This Month").tag(DateRange.thisMonth)
            Text("All Time").tag(DateRange.allTime)
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Chart

    private var chartSection: some View {
        Chart(dailyData) { item in
            BarMark(
                x: .value("Day", item.date, unit: .day),
                y: .value("Minutes", item.focusMinutes)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [HushColors.sage, HushColors.sage.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .chartXSelection(value: $selectedDate)
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                    .foregroundStyle(HushColors.textSecondary.opacity(0.2))
                AxisValueLabel()
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            }
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            }
        }
        .frame(height: 200)
        .padding(HushSpacing.lg)
        .background(HushColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
        .shadow(color: HushColors.shadow, radius: 4, y: 2)
        .onChange(of: selectedDate) { _, newDate in
            guard let date = newDate else {
                selectedSessions = []
                return
            }
            Task { await loadSessions(for: date) }
        }
    }

    // MARK: - Session List

    private var sessionList: some View {
        VStack(alignment: .leading, spacing: HushSpacing.sm) {
            Text("Sessions")
                .font(HushTypography.intervalLabel)
                .foregroundStyle(HushColors.textSecondary)

            ForEach(selectedSessions) { session in
                sessionRow(session)
            }
        }
    }

    private func sessionRow(_ session: FocusSession) -> some View {
        HStack(spacing: 0) {
            // Timeline left border
            RoundedRectangle(cornerRadius: 2)
                .fill(sessionBorderColor(session))
                .frame(width: 4)
                .padding(.vertical, HushSpacing.xs)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.startedAt, style: .time)
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.textPrimary)

                    Text(session.profileName)
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if session.wasCompletedFully {
                        Text("Complete")
                            .font(HushTypography.caption)
                            .foregroundStyle(HushColors.sage)
                    } else {
                        Text("\(session.completedWorkIntervals)/\(session.totalWorkIntervals)")
                            .font(HushTypography.caption)
                            .foregroundStyle(HushColors.textSecondary)
                    }

                    if !session.overrideEvents.isEmpty {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(HushColors.coral)
                                .frame(width: 6, height: 6)
                            Text("\(session.overrideEvents.count) override\(session.overrideEvents.count == 1 ? "" : "s")")
                                .font(.system(size: 11, weight: .regular, design: .rounded))
                                .foregroundStyle(HushColors.coral)
                        }
                    }
                }
            }
            .padding(.horizontal, HushSpacing.md)
            .padding(.vertical, HushSpacing.sm)
        }
        .background(HushColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
        .shadow(color: HushColors.shadow, radius: 2, y: 1)
    }

    private func sessionBorderColor(_ session: FocusSession) -> Color {
        if !session.overrideEvents.isEmpty { return HushColors.coral }
        if session.wasCompletedFully { return HushColors.sage }
        return HushColors.textSecondary.opacity(0.3)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HushSpacing.md) {
            Spacer()
                .frame(height: HushSpacing.xxl)

            Image(systemName: "clock.badge.checkmark")
                .font(.system(size: 60))
                .foregroundStyle(HushColors.sage.opacity(0.5))

            Text("Complete your first focus session\nto see stats here.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Data Loading

    private func loadStats() async {
        stats = (try? await dataManager.fetchStats(for: selectedRange))
            ?? SessionStats(totalFocusSeconds: 0, sessionsCompleted: 0,
                           sessionsAbandoned: 0, overrideCount: 0, totalWorkIntervals: 0)
        await loadDailyData()
        selectedDate = nil
        selectedSessions = []
    }

    private func loadDailyData() async {
        let calendar = Calendar.current
        guard let interval = selectedRange.dateInterval() else {
            // All time: load last 90 days
            let end = Date.now
            let start = calendar.date(byAdding: .day, value: -90, to: end)!
            dailyData = await buildDailyData(from: start, to: end)
            return
        }
        dailyData = await buildDailyData(from: interval.start, to: interval.end)
    }

    private func buildDailyData(from start: Date, to end: Date) async -> [DailyFocusData] {
        let calendar = Calendar.current
        var result: [DailyFocusData] = []
        var cursor = start

        while cursor < end {
            let sessions = (try? await dataManager.fetchSessions(for: cursor)) ?? []
            let minutes = sessions.reduce(0) { $0 + $1.totalFocusSeconds } / 60
            result.append(DailyFocusData(date: cursor, focusMinutes: minutes))
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
        }
        return result
    }

    private func loadSessions(for date: Date) async {
        selectedSessions = ((try? await dataManager.fetchSessions(for: date)) ?? [])
            .sorted { $0.startedAt > $1.startedAt }
    }
}

// MARK: - Supporting Types

/// Data point for the daily bar chart.
struct DailyFocusData: Identifiable {
    let date: Date
    let focusMinutes: Int
    var id: Date { date }
}

// MARK: - DateRange Conformances

extension DateRange: Hashable {}
