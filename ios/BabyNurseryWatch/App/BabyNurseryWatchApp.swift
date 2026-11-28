import SwiftData
import SwiftUI

@main
struct BabyNurseryWatchApp: App {
    @UIApplicationDelegateAdaptor(PushRegistrationService.self) private var pushRegistration
    @StateObject private var appState: AppState

    init() {
        let context = PersistenceController.mainContext
        LegacyNurseryStoreMigrator.migrateIfNeeded(context: context)
        _appState = StateObject(wrappedValue: AppState(modelContext: context))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .tint(DesignColors.sage)
        }
        .modelContainer(PersistenceController.shared)
    }
}