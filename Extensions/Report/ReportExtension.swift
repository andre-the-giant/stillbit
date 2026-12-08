import DeviceActivity
import ExtensionKit
import StillBitScreenTime
import SwiftUI

/// Usage stats, rendered by iOS inside StillBit. This extension can read usage but can't send it anywhere.
@main
struct StillBitReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TodayReport { TodayReportView(summary: $0) }
        TodaySummaryReport { TodaySummaryView(summary: $0) }
        WeekReport { WeekReportView(summary: $0) }
    }
}

nonisolated struct TodayReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .today
    let content: (UsageSummary) -> TodayReportView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> UsageSummary {
        await UsageAggregator.summarize(data)
    }
}

nonisolated struct TodaySummaryReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .todaySummary
    let content: (UsageSummary) -> TodaySummaryView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> UsageSummary {
        await UsageAggregator.summarize(data)
    }
}

nonisolated struct WeekReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .week
    let content: (UsageSummary) -> WeekReportView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> UsageSummary {
        await UsageAggregator.summarize(data)
    }
}
