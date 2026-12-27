import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("车况", systemImage: "car.fill") }
            ControlView()
                .tabItem { Label("车控", systemImage: "lock.shield.fill") }
            RecordsView()
                .tabItem { Label("记录", systemImage: "bolt.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
        .tint(Color.accentColor)
    }
}
