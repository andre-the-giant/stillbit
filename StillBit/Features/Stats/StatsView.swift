import DeviceActivity
import StillBitDesign
import StillBitScreenTime
import SwiftUI

/// Today and last-7-days usage, drawn by the report extension (iOS keeps the data private to it).
struct StatsView: View {
    enum Period: Hashable { case today, week }
    @State private var period: Period = .week
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            Picker(selection: $period) {
                Text("Today").tag(Period.today)
                Text("7 days").tag(Period.week)
            } label: {
                Text("Period")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.xs)

            ZStack {
                // Shown until iOS finishes drawing the report on top.
                ProgressView().accessibilityLabel(Text("Loading stats"))
                switch period {
                case .today:
                    DeviceActivityReport(.today, filter: ReportFilters.today())
                case .week:
                    DeviceActivityReport(.week, filter: ReportFilters.lastSevenDays())
                }
            }
        }
        .stillBackground()
        .navigationTitle("Stats")
        .id(model.state.settings) // re-render after returning to the app
    }
}
