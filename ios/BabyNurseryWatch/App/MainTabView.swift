import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var nurseryTabIcon = "heart.text.square"
    @State private var alertsTabIcon = "bell"

    var body: some View {
        TabView {
            NurseryListView()
                .tabItem {
                    Label("Nursery", systemImage: nurseryTabIcon)
                }

            AlertsInboxView()
                .tabItem {
                    Label("Alerts", systemImage: alertsTabIcon)
                }
                .badge(appState.unreadAlertCount)
        }
        .tint(DesignColors.sage)
        .onChange(of: appState.unreadAlertCount) { _, count in
            let next = count > 0 ? "bell.badge.fill" : "bell"
            if reduceMotion {
                alertsTabIcon = next
            } else {
                withAnimation(DesignMotion.gentleSpring) {
                    alertsTabIcon = next
                }
            }
        }
        .onAppear {
            nurseryTabIcon = "heart.text.square.fill"
        }
    }
}