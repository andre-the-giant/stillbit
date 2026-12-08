import SwiftUI
import WidgetKit

@main
struct StillBitWidgetBundle: WidgetBundle {
    var body: some Widget { StatusWidget() }
}

struct StatusEntry: TimelineEntry { let date: Date }

struct StatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatusEntry { StatusEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (StatusEntry) -> Void) { completion(StatusEntry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<StatusEntry>) -> Void) {
        completion(Timeline(entries: [StatusEntry(date: .now)], policy: .never))
    }
}

struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StillBitStatus", provider: StatusProvider()) { _ in
            Text("StillBit").containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("StillBit")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
