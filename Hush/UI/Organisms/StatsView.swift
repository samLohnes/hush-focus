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
            .foregroundStyle(HushColors.sage)
            .cornerRadius(4)
        }
        .chartXSelection(value: $selectedDate)
        .chartYAxisLabel("minutes")
        .frame(height: 200)
        .padding(.vertical, HushSpacing.sm)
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
        HStack {
            Text(session.startedAt, style: .time)
                .font(HushTypography.body)

            Text(session.profileName)
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.textSecondary)

            Spacer()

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
                Circle()
                    .fill(HushColors.coral)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(HushSpacing.sm)
        .background(HushColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8))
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
