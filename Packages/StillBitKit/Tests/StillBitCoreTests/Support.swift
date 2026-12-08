import Foundation
@testable import StillBitCore

/// Gregorian, UTC, week starting Monday. 2026-12-07 is a Monday.
let testCalendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    c.firstWeekday = 2
    return c
}()

func at(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int = 0, _ s: Int = 0) -> Date {
    testCalendar.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi, second: s))!
}

/// Monday 7 December 2026 at h:mi.
func monday(_ h: Int, _ mi: Int = 0) -> Date { at(2026, 12, 7, h, mi) }

final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date
    init(_ date: Date) { value = date }
    var now: Date { lock.withLock { value } }
    func set(_ date: Date) { lock.withLock { value = date } }
    func advance(minutes: Int) { lock.withLock { value = value.addingTimeInterval(Double(minutes * 60)) } }
}

final class FakeShields: ShieldStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var _applied: [BlockSource: ShieldSpec] = [:]
    var applied: [BlockSource: ShieldSpec] { lock.withLock { _applied } }
    var sources: Set<BlockSource> { Set(applied.keys) }
    func apply(_ spec: ShieldSpec, for source: BlockSource) { lock.withLock { _applied[source] = spec } }
    func clear(_ source: BlockSource) { lock.withLock { _applied[source] = nil } }
}

final class FakeScheduler: ActivityScheduling, @unchecked Sendable {
    struct Failure: Error {}
    private let lock = NSLock()
    private var _monitored: [String: ActivitySpec] = [:]
    private var _starts: [String] = []
    var failNextStart = false

    var monitored: [String: ActivitySpec] { lock.withLock { _monitored } }
    var starts: [String] { lock.withLock { _starts } }

    func startMonitoring(_ spec: ActivitySpec) throws {
        try lock.withLock {
            if failNextStart { failNextStart = false; throw Failure() }
            _monitored[spec.rawID] = spec
            _starts.append(spec.rawID)
        }
    }
    func stopMonitoring(_ ids: [ActivityID]) { lock.withLock { ids.forEach { _monitored[$0.rawValue] = nil } } }
    func monitoredActivities() -> [ActivityID] { lock.withLock { _monitored.keys.compactMap(ActivityID.init(rawValue:)) } }
}

func makeStore() -> SharedStore {
    let defaults = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
    return SharedStore(defaults: defaults)
}

func makeList(_ name: String = "Social", empty: Bool = false) -> BlockList {
    BlockList(name: name, selectionData: Data(name.utf8), appCount: empty ? 0 : 3)
}

struct Harness {
    let store = makeStore()
    let shields = FakeShields()
    let scheduler = FakeScheduler()
    let clock: TestClock
    let engine: BlockingEngine

    init(now: Date = monday(10), includesPastActivity: Bool = false, license: License = .unlocked) {
        let clock = TestClock(now)
        self.clock = clock
        store.license = license
        engine = BlockingEngine(store: store, shields: shields, scheduler: scheduler, calendar: testCalendar,
                                includesPastActivity: includesPastActivity, now: { clock.now })
    }

    @discardableResult
    func addList(_ name: String = "Social") -> BlockList {
        let list = makeList(name)
        store.lists.append(list)
        return list
    }
}
