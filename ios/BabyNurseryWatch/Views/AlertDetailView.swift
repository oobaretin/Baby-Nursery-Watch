import BabyNurseryWatchCore
import SwiftUI

struct AlertDetailView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let match: RecallMatch

    @State private var successPulse = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.spaceXL) {
                ConfidenceBadge(confidence: match.confidence)

                if match.confidence == .possible {
                    possibleCallout
                        .cautionRevealMask()
                }

                Text(match.headline)
                    .font(DesignTypography.hero())
                    .minimumScaleFactor(0.85)

                Text(match.rationale)
                    .font(DesignTypography.body())
                    .foregroundStyle(.secondary)

                if let item = appState.items.first(where: { $0.id == match.itemID }) {
                    savedItemCard(item)
                }

                Button(role: .destructive) {
                    appState.dismissMatch(match)
                    HapticFeedback.lightImpact()
                    dismiss()
                } label: {
                    Label("Not my product — dismiss", systemImage: "xmark.circle")
                        .font(DesignTypography.caption())
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .frame(minHeight: DesignTokens.minTapTarget)
                .accessibilityHint("Removes this alert from your list")

                AppTheme.disclaimerFooter(
                    "Informational only. Not medical advice about infant feeding."
                )
            }
            .padding(DesignTokens.spaceL)
            .padding(.bottom, 100)
        }
        .background(DesignColors.cream)
        .navigationTitle("Alert")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if let url = match.officialURL {
                PrimaryActionBar(
                    primaryTitle: "Open official notice",
                    primaryIcon: "safari.fill",
                    onPrimary: {
                        openURL(url)
                        HapticFeedback.lightImpact()
                    }
                )
            }
        }
        .successPulse($successPulse)
        .onAppear {
            appState.markMatchRead(match)
        }
    }

    private var possibleCallout: some View {
        HStack(alignment: .top, spacing: DesignTokens.spaceM) {
            Image(systemName: "hand.raised.fill")
                .foregroundStyle(DesignColors.terracotta)
            Text("Possible match — compare your exact product, lot, and brand on the official notice before taking action.")
                .font(DesignTypography.body())
        }
        .padding(DesignTokens.spaceL)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                .fill(DesignColors.terracotta.opacity(0.12))
        )
        .accessibilityElement(children: .combine)
    }

    private func savedItemCard(_ item: NurseryItem) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            Text("Your saved item")
                .font(DesignTypography.caption())
                .foregroundStyle(.secondary)
            Text(item.brand)
                .font(DesignTypography.brandHeadline())
            Text(item.productName)
                .foregroundStyle(.secondary)
            Text(item.category.displayName)
                .font(DesignTypography.caption())
                .foregroundStyle(DesignColors.steelBlue)
        }
        .padding(DesignTokens.spaceL)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                .fill(DesignColors.card)
                .shadow(color: DesignColors.playfulShadow, radius: 4, y: 2)
        )
    }
}