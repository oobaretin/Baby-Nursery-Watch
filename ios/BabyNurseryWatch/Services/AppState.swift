import BabyNurseryWatchCore
import Combine
import Foundation
import SwiftData
import UIKit

@MainActor
final class AppState: ObservableObject {
    static let freeItemLimit = 8

    @Published private(set) var items: [NurseryItem] = []
    @Published private(set) var matches: [RecallMatch] = []
    @Published var hasCompletedOnboarding: Bool
    @Published var notificationsOptIn: Bool
    @Published var lastCheckedAt: Date?
    @Published var isCheckingRecalls = false
    @Published var checkError: String?
    @Published var backendBaseURL: String
    @Published var shouldPresentFirstAdd = false
    @Published var showDeveloperSettings = false

    private let nurseryRepository: NurseryRepository
    private let recallRepository: RecallRepository

    let subscriptionManager = SubscriptionManager()
    let matchService = MatchService()
    let backendClient = BackendClient()

    var isPro: Bool { subscriptionManager.isPro }

    var unreadAlertCount: Int {
        visibleMatches.filter { !$0.isRead }.count
    }

    var visibleMatches: [RecallMatch] {
        matches.filter { !$0.isDismissed }
    }

    var itemsWithStatus: [NurseryItemWithStatus] {
        let active = visibleMatches
        return items
            .map { NurseryItemWithStatus(item: $0, matches: active) }
            .sorted { lhs, rhs in
                if lhs.status != rhs.status {
                    return lhs.status == .review
                }
                return lhs.item.brand.localizedCaseInsensitiveCompare(rhs.item.brand) == .orderedAscending
            }
    }

    var reviewCount: Int {
        itemsWithStatus.filter { $0.status == .review }.count
    }

    var itemsUsedSummary: String {
        if isPro { return "Unlimited items" }
        return "\(items.count) of \(Self.freeItemLimit) items"
    }

    init(modelContext: ModelContext) {
        nurseryRepository = NurseryRepository(context: modelContext)
        recallRepository = RecallRepository(context: modelContext)

        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Keys.onboarding)
        notificationsOptIn = UserDefaults.standard.bool(forKey: Keys.notifications)
        backendBaseURL = UserDefaults.standard.string(forKey: Keys.backendURL) ?? ""

        items = (try? nurseryRepository.fetchItems()) ?? []
        matches = (try? recallRepository.fetchMatches()) ?? []
        lastCheckedAt = recallRepository.loadLastChecked()

        Task {
            await subscriptionManager.refreshEntitlements()
        }

        NotificationCenter.default.addObserver(
            forName: .didRegisterDeviceToken,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self, let token = note.object as? String else { return }
            Task { await self.registerPushToken(token) }
        }
    }

    func registerPushToken(_ token: String) async {
        guard isPro, notificationsOptIn, !backendBaseURL.isEmpty else { return }
        try? await backendClient.registerDevice(
            baseURL: backendBaseURL,
            token: token,
            isPro: true,
            optIn: true
        )
    }

    func completeOnboarding(optInNotifications: Bool) {
        hasCompletedOnboarding = true
        notificationsOptIn = optInNotifications
        UserDefaults.standard.set(true, forKey: Keys.onboarding)
        UserDefaults.standard.set(optInNotifications, forKey: Keys.notifications)
        if items.isEmpty {
            shouldPresentFirstAdd = true
        }
    }

    func canAddItem() -> Bool {
        isPro || items.count < Self.freeItemLimit
    }

    func addItem(_ item: NurseryItem, runCheck: Bool = true) throws {
        guard canAddItem() else {
            throw NurseryError.itemLimitReached
        }
        var next = items
        next.append(item)
        items = next
        try nurseryRepository.replaceAll(next)
        HapticFeedback.success()
        if runCheck {
            Task { await runRecallCheck(force: true) }
        }
    }

    func deleteItems(at offsets: IndexSet) {
        var next = items
        next.remove(atOffsets: offsets)
        items = next
        try? nurseryRepository.replaceAll(next)
    }

    func runRecallCheck(force: Bool = true) async {
        guard force || isPro else { return }
        guard !items.isEmpty else { return }
        isCheckingRecalls = true
        checkError = nil
        defer { isCheckingRecalls = false }

        do {
            let recalls: [RecallRecord]
            if isPro, !backendBaseURL.isEmpty {
                recalls = try await backendClient.fetchCachedRecalls(baseURL: backendBaseURL)
            } else {
                recalls = try await matchService.fetchGovernmentRecalls()
            }

            let fresh = RecallMatchOrchestrator().match(items: items, recalls: recalls)
            let merged = mergeMatches(existing: matches, incoming: fresh)
            matches = merged
            try recallRepository.replaceAll(merged)
            lastCheckedAt = Date()
            try recallRepository.saveLastChecked(lastCheckedAt)

            if reviewCount > 0 {
                HapticFeedback.warning()
            } else {
                HapticFeedback.success()
            }
        } catch {
            checkError = UserFacingNetworkError.message(for: error)
            HapticFeedback.error()
        }
    }

    func markMatchRead(_ match: RecallMatch) {
        guard let index = matches.firstIndex(where: { $0.id == match.id }) else { return }
        matches[index].isRead = true
        try? recallRepository.replaceAll(matches)
    }

    func dismissMatch(_ match: RecallMatch) {
        guard let index = matches.firstIndex(where: { $0.id == match.id }) else { return }
        matches[index].isDismissed = true
        matches[index].isRead = true
        try? recallRepository.replaceAll(matches)
        HapticFeedback.lightImpact()
    }

    func activeMatches(for itemID: UUID) -> [RecallMatch] {
        visibleMatches.filter { $0.itemID == itemID }
    }

    func saveBackendURL(_ url: String) {
        backendBaseURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(backendBaseURL, forKey: Keys.backendURL)
    }

    private func mergeMatches(existing: [RecallMatch], incoming: [RecallMatch]) -> [RecallMatch] {
        var byKey: [String: RecallMatch] = [:]
        for match in existing {
            byKey[matchKey(match)] = match
        }
        for match in incoming {
            let key = matchKey(match)
            if let prior = byKey[key] {
                byKey[key] = RecallMatch(
                    id: prior.id,
                    itemID: match.itemID,
                    recallID: match.recallID,
                    source: match.source,
                    confidence: max(prior.confidence, match.confidence),
                    headline: match.headline,
                    rationale: match.rationale,
                    officialURL: match.officialURL,
                    matchedAt: match.matchedAt,
                    isRead: prior.isRead,
                    isDismissed: prior.isDismissed
                )
            } else {
                byKey[key] = match
            }
        }
        return byKey.values.sorted { $0.matchedAt > $1.matchedAt }
    }

    private func matchKey(_ match: RecallMatch) -> String {
        "\(match.itemID.uuidString)|\(match.recallID)|\(match.source.rawValue)"
    }

    private enum Keys {
        static let onboarding = "bnw.onboarding.completed"
        static let notifications = "bnw.notifications.optin"
        static let backendURL = "bnw.backend.baseURL"
    }
}

enum NurseryError: LocalizedError {
    case itemLimitReached

    var errorDescription: String? {
        switch self {
        case .itemLimitReached:
            return "Free plan includes up to 8 nursery items. Upgrade to Pro for unlimited tracking."
        }
    }
}