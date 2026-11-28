import Foundation
import StoreKit

@MainActor
final class SubscriptionManager: ObservableObject {
    static let monthlyID = "babynurserywatch.pro.monthly"
    static let yearlyID = "babynurserywatch.pro.yearly"
    private static let productIDs: Set<String> = [monthlyID, yearlyID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPro = false
    @Published private(set) var isLoadingProducts = false
    @Published var productLoadError: String?
    @Published var purchaseMessage: String?

    private var updates: Task<Void, Never>?

    init() {
        updates = listenForTransactions()
        Task { await loadProducts() }
    }

    deinit {
        updates?.cancel()
    }

    func loadProducts() async {
        isLoadingProducts = true
        productLoadError = nil
        defer { isLoadingProducts = false }

        do {
            let loaded = try await Product.products(for: Array(Self.productIDs))
            let sorted = loaded.sorted { $0.price < $1.price }
            products = sorted
            if sorted.isEmpty {
                productLoadError = storeKitSetupHint
            }
        } catch {
            products = []
            productLoadError = userFacingMessage(for: error)
        }
        await refreshEntitlements()
    }

    func purchase(productID: String) async {
        do {
            let resolved = try await Product.products(for: [productID])
            guard let product = resolved.first else {
                purchaseMessage = productLoadError ?? storeKitSetupHint
                return
            }
            await purchase(product)
        } catch {
            purchaseMessage = userFacingMessage(for: error)
        }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    purchaseMessage = "Pro is active. Thank you for supporting Baby & Nursery Watch."
                }
            case .userCancelled:
                purchaseMessage = nil
            case .pending:
                purchaseMessage = "Purchase pending approval."
            @unknown default:
                break
            }
        } catch {
            purchaseMessage = userFacingMessage(for: error)
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, Self.productIDs.contains(transaction.productID) {
                active = true
            }
        }
        isPro = active
    }

    func restore() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            purchaseMessage = isPro ? "Purchases restored." : "No active Pro subscription found."
        } catch {
            purchaseMessage = userFacingMessage(for: error)
        }
    }

    private var storeKitSetupHint: String {
        #if DEBUG
        return "Plans didn't load. Run from Xcode with Scheme → Edit Scheme → Run → Options → StoreKit Configuration = Products.storekit (in the ios folder)."
        #else
        return "Unable to load subscription plans. Check your connection and try again."
        #endif
    }

    private func userFacingMessage(for error: Error) -> String {
        #if DEBUG
        return error.localizedDescription
        #else
        return "Something went wrong with the App Store. Please try again later."
        #endif
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }
}

struct PaywallPlanFallback: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let priceLabel: String
}