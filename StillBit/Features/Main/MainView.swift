import StillBitDesign
import SwiftUI

struct MainView: View {
    enum Tab: Hashable { case today, lists, rules, stats, settings }
    @Environment(AppModel.self) private var model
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
        .sheet(item: Binding(get: { model.unlockReason }, set: { model.unlockReason = $0 })) { reason in
            UnlockView(reason: reason)
        }
        .onOpenURL { url in
            // stillbit://today from the widget
            if url.host() == "today" { tab = .today }
        }
        .alert(Text("Couldn't do that"), isPresented: Binding(
            get: { model.lastError != nil },
            set: { if !$0 { model.lastError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.lastError?.message ?? "")
        }
    }
}
