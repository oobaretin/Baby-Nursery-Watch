import BabyNurseryWatchCore
import Foundation
import Observation

@MainActor
@Observable
final class AlertsViewModel {
    private let appState: AppState

    var successPulse = false

    init(appState: AppState) {
        self.appState = appState
    }

    var matches: [RecallMatch] { appState.visibleMatches }
    var isEmpty: Bool { matches.isEmpty }
    var isChecking: Bool { appState.isCheckingRecalls }
    var lastChecked: Date? { appState.lastCheckedAt }
    var hasItems: Bool { !appState.items.isEmpty }

    var possibleCount: Int {
        matches.filter { $0.confidence == .possible && !$0.isRead }.count
    }

    func refresh() {
        Task {
            await appState.runRecallCheck(force: true)
            if appState.checkError == nil {
                successPulse = true
            }
        }
    }
}