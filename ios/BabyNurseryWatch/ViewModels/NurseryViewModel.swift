import BabyNurseryWatchCore
import Observation
import SwiftUI

@MainActor
@Observable
final class NurseryViewModel {
    private let appState: AppState

    var showAdd = false
    var showPaywall = false
    var showSettings = false
    var successPulse = false

    init(appState: AppState) {
        self.appState = appState
    }

    var rows: [NurseryItemWithStatus] { appState.itemsWithStatus }
    var isEmpty: Bool { appState.items.isEmpty }
    var isChecking: Bool { appState.isCheckingRecalls }
    var reviewCount: Int { appState.reviewCount }
    var itemsSummary: String { appState.itemsUsedSummary }
    var lastChecked: Date? { appState.lastCheckedAt }

    func addTapped() {
        if appState.canAddItem() {
            showAdd = true
        } else {
            showPaywall = true
        }
    }

    func checkRecalls() {
        Task {
            await appState.runRecallCheck(force: true)
            if appState.checkError == nil {
                successPulse = true
            }
        }
    }

    func delete(at offsets: IndexSet) {
        appState.deleteItems(at: offsets)
        HapticFeedback.lightImpact()
    }
}