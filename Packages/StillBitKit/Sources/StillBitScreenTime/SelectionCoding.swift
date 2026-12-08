#if os(iOS)
import FamilyControls
import Foundation
import ManagedSettings

/// Encodes `FamilyActivitySelection` to and from the opaque `Data` stored by Core.
public enum SelectionCoding {
    public static func encode(_ selection: FamilyActivitySelection) -> Data {
        (try? JSONEncoder().encode(selection)) ?? Data()
    }

    public static func decode(_ data: Data) -> FamilyActivitySelection {
        guard !data.isEmpty, let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return FamilyActivitySelection()
        }
        return s
    }

    /// True when `new` keeps every app, category and website of `old` (it only adds).
    public static func isSuperset(_ new: FamilyActivitySelection, of old: FamilyActivitySelection) -> Bool {
        new.applicationTokens.isSuperset(of: old.applicationTokens)
            && new.categoryTokens.isSuperset(of: old.categoryTokens)
            && new.webDomainTokens.isSuperset(of: old.webDomainTokens)
    }

    /// Union of several selections' tokens.
    public struct Tokens {
        public var applications: Set<ApplicationToken> = []
        public var categories: Set<ActivityCategoryToken> = []
        public var webDomains: Set<WebDomainToken> = []
    }

    public static func union(_ datas: [Data]) -> Tokens {
        var t = Tokens()
        for d in datas {
            let s = decode(d)
            t.applications.formUnion(s.applicationTokens)
            t.categories.formUnion(s.categoryTokens)
            t.webDomains.formUnion(s.webDomainTokens)
        }
        return t
    }
}

public extension BlockListCounts {
    init(_ selection: FamilyActivitySelection) {
        self.init(apps: selection.applicationTokens.count, categories: selection.categoryTokens.count,
                  webDomains: selection.webDomainTokens.count)
    }
}

/// Item counts of a selection, for display.
public struct BlockListCounts: Equatable, Sendable {
    public var apps: Int
    public var categories: Int
    public var webDomains: Int
    public init(apps: Int, categories: Int, webDomains: Int) {
        self.apps = apps; self.categories = categories; self.webDomains = webDomains
    }
}
#endif
