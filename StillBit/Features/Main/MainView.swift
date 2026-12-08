import StillBitDesign
import SwiftUI

struct MainView: View {
    enum Tab: Hashable { case today, lists, rules, stats, settings }
    @State private var tab: Tab = .today

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { TodayView() }
                .tabItem { Label("Today", systemImage: "sun.horizon") }
                .tag(Tab.today)
            NavigationStack { ListsView() }
                .tabItem { Label("Lists", systemImage: "square.stack.3d.up") }
                .tag(Tab.lists)
            NavigationStack { RulesView() }
                .tabItem { Label("Rules", systemImage: "calendar.badge.clock") }
                .tag(Tab.rules)
            NavigationStack { StatsView() }
                .tabItem { Label("Stats", systemImage: "chart.bar.xaxis") }
                .tag(Tab.stats)
            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
    }
}

// Placeholders, replaced feature by feature.
struct TodayView: View { var body: some View { Color.clear.stillBackground().navigationTitle("Today") } }
struct ListsView: View { var body: some View { Color.clear.stillBackground().navigationTitle("Lists") } }
struct RulesView: View { var body: some View { Color.clear.stillBackground().navigationTitle("Rules") } }
struct StatsView: View { var body: some View { Color.clear.stillBackground().navigationTitle("Stats") } }
struct SettingsView: View { var body: some View { Color.clear.stillBackground().navigationTitle("Settings") } }
