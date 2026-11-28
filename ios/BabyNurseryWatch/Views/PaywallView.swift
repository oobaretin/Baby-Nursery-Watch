import StoreKit
import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var successPulse = false
    @State private var selectedPlanID: String?

    private let fallbackPlans: [PaywallPlanFallback] = [
        PaywallPlanFallback(
            id: SubscriptionManager.monthlyID,
            title: "Pro Monthly",
            subtitle: "Billed monthly",
            priceLabel: "$4.99"
        ),
        PaywallPlanFallback(
            id: SubscriptionManager.yearlyID,
            title: "Pro Yearly",
            subtitle: "Best value · billed yearly",
            priceLabel: "$39.99"
        ),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.spaceXL) {
                    Image("BrandLogoStacked")
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 96)
                        .padding(.top, DesignTokens.spaceM)
                        .successPulse($successPulse)

                    Text("Peace of mind for your nursery")
                        .font(DesignTypography.hero())
                        .multilineTextAlignment(.center)

                    Text("Unlimited items, checks when you add products, optional push alerts, and daycare PDF export.")
                        .font(DesignTypography.body())
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, DesignTokens.spaceL)

                    featureCard

                    plansSection

                    if let error = appState.subscriptionManager.productLoadError {
                        Text(error)
                            .font(DesignTypography.caption())
                            .foregroundStyle(DesignColors.terracotta)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DesignTokens.spaceL)
                    }

                    Button("Restore purchases") {
                        Task { await appState.subscriptionManager.restore() }
                    }
                    .font(DesignTypography.caption())
                    .frame(minHeight: DesignTokens.minTapTarget)

                    if let message = appState.subscriptionManager.purchaseMessage {
                        Text(message)
                            .font(DesignTypography.caption())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DesignTokens.spaceL)
                    }

                    AppTheme.disclaimerFooter("Subscriptions renew automatically unless canceled in Apple ID settings.")

                    LegalFooterLinks()
                }
                .padding(.bottom, DesignTokens.spaceXXL)
            }
            .background(DesignColors.cream)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(DesignColors.steelBlue)
                }
            }
            .task {
                await appState.subscriptionManager.loadProducts()
            }
        }
    }

    private var featureCard: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
            paywallRow("Unlimited nursery items", icon: "infinity")
            paywallRow("Checks when you add items", icon: "arrow.triangle.2.circlepath")
            paywallRow("Push when new matches appear", icon: "bell.badge")
            paywallRow("PDF list for daycare", icon: "doc.richtext")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.spaceL)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                .fill(DesignColors.card)
                .shadow(color: DesignColors.playfulShadow, radius: 6, y: 2)
        )
        .padding(.horizontal, DesignTokens.spaceL)
    }

    @ViewBuilder
    private var plansSection: some View {
        if appState.subscriptionManager.isLoadingProducts && appState.subscriptionManager.products.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
                RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                    .fill(DesignColors.sage.opacity(0.15))
                    .frame(height: 56)
                RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                    .fill(DesignColors.sage.opacity(0.15))
                    .frame(height: 56)
            }
            .redacted(reason: .placeholder)
            .padding(.horizontal, DesignTokens.spaceL)
            .accessibilityLabel("Loading subscription plans")
        } else if !appState.subscriptionManager.products.isEmpty {
            ForEach(appState.subscriptionManager.products, id: \.id) { product in
                planButton(
                    title: product.displayName,
                    subtitle: product.id.contains("yearly") ? "Best value" : "Flexible monthly",
                    price: product.displayPrice,
                    selected: selectedPlanID == product.id
                ) {
                    selectedPlanID = product.id
                    Task {
                        await appState.subscriptionManager.purchase(product)
                        if appState.isPro {
                            successPulse = true
                            HapticFeedback.success()
                        }
                    }
                }
            }
        } else {
            ForEach(fallbackPlans) { plan in
                planButton(
                    title: plan.title,
                    subtitle: plan.subtitle,
                    price: plan.priceLabel,
                    selected: selectedPlanID == plan.id
                ) {
                    selectedPlanID = plan.id
                    Task {
                        await appState.subscriptionManager.purchase(productID: plan.id)
                        if appState.isPro {
                            successPulse = true
                            HapticFeedback.success()
                        }
                    }
                }
            }

            Button("Retry loading prices") {
                Task { await appState.subscriptionManager.loadProducts() }
            }
            .font(DesignTypography.caption())
        }
    }

    private func planButton(
        title: String,
        subtitle: String,
        price: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                    Text(title)
                        .font(DesignTypography.brandHeadline())
                    Text(subtitle)
                        .font(DesignTypography.caption())
                        .foregroundStyle(subtitle.contains("Best") ? DesignColors.terracotta : .secondary)
                }
                Spacer()
                Text(price)
                    .font(DesignTypography.brandHeadline())
            }
            .padding(DesignTokens.spaceL)
            .frame(minHeight: DesignTokens.minTapTarget)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                    .fill(DesignColors.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                            .stroke(selected ? DesignColors.sage : DesignColors.sage.opacity(0.3), lineWidth: selected ? 2 : 1)
                    )
            )
            .scaleEffect(selected && !reduceMotion ? 1.02 : 1)
            .animation(reduceMotion ? nil : DesignMotion.playfulSpring, value: selected)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, DesignTokens.spaceL)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func paywallRow(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(DesignTypography.body())
    }
}