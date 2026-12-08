import DeviceActivity
import ExtensionKit
import SwiftUI

@main
struct StillBitReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TodayReport { TodayReportView(summary: $0) }
    }
}

extension DeviceActivityReport.Context {
    static let today = Self("today")
}

nonisolated struct TodayReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .today
    let content: (String) -> TodayReportView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> String {
        ""
    }
}

struct TodayReportView: View {
    let summary: String
    var body: some View { Text(summary) }
}
