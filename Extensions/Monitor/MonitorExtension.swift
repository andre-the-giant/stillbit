import DeviceActivity
import Foundation
import StillBitScreenTime
import os

/// Applies and removes shields when schedules, limits, sessions and breaks start and end.
/// All logic lives in `BlockingEngine`; this class only forwards the callbacks.
final class MonitorExtension: DeviceActivityMonitor {
    private let engine = ScreenTime.makeEngine()
    private let log = Logger(subsystem: "com.yourwebsquad.stillbit", category: "Monitor")

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        log.info("intervalDidStart \(activity.rawValue, privacy: .public)")
        engine.intervalDidStart(activity.rawValue)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        log.info("intervalDidEnd \(activity.rawValue, privacy: .public)")
        engine.intervalDidEnd(activity.rawValue)
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        log.info("threshold \(event.rawValue, privacy: .public) in \(activity.rawValue, privacy: .public)")
        engine.eventDidReachThreshold(event.rawValue, activity: activity.rawValue)
    }

    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
    }
}
