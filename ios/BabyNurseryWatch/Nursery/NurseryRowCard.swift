import BabyNurseryWatchCore
import SwiftUI

struct NurseryRowCard: View {
    let row: NurseryItemWithStatus
    let namespace: Namespace.ID

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.spaceM) {
            VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                Text(row.item.brand)
                    .font(DesignTypography.brandHeadline())
                    .matchedGeometryEffect(id: "brand-\(row.id)", in: namespace)
                Text(row.item.productName)
                    .font(DesignTypography.body())
                    .foregroundStyle(.secondary)
                Text(row.item.category.displayName)
                    .font(DesignTypography.caption())
                    .foregroundStyle(DesignColors.steelBlue)
            }
            Spacer(minLength: DesignTokens.spaceS)
            StatusChip(status: row.status, confidence: row.highestConfidence)
        }
        .padding(DesignTokens.spaceM)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                .fill(DesignColors.card)
                .matchedGeometryEffect(id: "card-\(row.id)", in: namespace)
                .shadow(color: DesignColors.playfulShadow, radius: row.status == .review ? 8 : 4, y: 3)
        )
        .padding(.vertical, DesignTokens.spaceXS)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.item.brand) \(row.item.productName), \(row.status == .clear ? "clear" : "needs review")")
    }
}