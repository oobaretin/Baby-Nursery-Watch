import BabyNurseryWatchCore
import SwiftUI

struct ConfidenceBadge: View {
    let confidence: MatchConfidence

    var body: some View {
        HStack(spacing: DesignTokens.spaceXS) {
            Image(systemName: confidence == .strong ? "exclamationmark.shield.fill" : "questionmark.circle.fill")
                .font(.caption)
                .contentTransition(.symbolEffect(.replace))
            Text(confidence == .strong ? "Strong" : "Possible")
                .font(DesignTypography.caption().weight(.bold))
        }
        .padding(.horizontal, DesignTokens.spaceM)
        .padding(.vertical, DesignTokens.spaceS)
        .background(confidence == .strong ? DesignColors.strongAlert.opacity(0.18) : DesignColors.terracotta.opacity(0.18))
        .foregroundStyle(confidence == .strong ? DesignColors.strongAlert : DesignColors.terracotta)
        .clipShape(Capsule())
        .accessibilityLabel(confidence == .strong ? "Strong match" : "Possible match, review carefully")
    }
}

struct AlertRowCard: View {
    let match: RecallMatch

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            HStack {
                ConfidenceBadge(confidence: match.confidence)
                if !match.isRead {
                    Circle()
                        .fill(DesignColors.terracotta)
                        .frame(width: 8, height: 8)
                        .accessibilityHidden(true)
                }
                Spacer()
                Text(match.matchedAt, style: .date)
                    .font(DesignTypography.caption())
                    .foregroundStyle(.tertiary)
            }

            Text(match.headline)
                .font(DesignTypography.brandHeadline())
                .lineLimit(2)
                .foregroundStyle(match.isRead ? .secondary : .primary)

            Text(match.source.displayName)
                .font(DesignTypography.caption())
                .foregroundStyle(DesignColors.steelBlue)
        }
        .padding(DesignTokens.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                .fill(DesignColors.card)
                .shadow(color: DesignColors.playfulShadow, radius: match.isRead ? 2 : 6, y: 2)
        )
        .opacity(match.isRead ? 0.9 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityHint(match.confidence == .possible ? "Possible match. Verify with the official source." : "")
    }
}