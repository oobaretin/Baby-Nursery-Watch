import SwiftUI

enum AppTheme {
    static let accent = DesignColors.sage
    static let background = DesignColors.cream
    static let terracotta = DesignColors.terracotta
    static let steelBlue = DesignColors.steelBlue
    static let card = DesignColors.card.opacity(0.92)
    static let caution = DesignColors.caution
    static let strongAlert = DesignColors.strongAlert

    static func disclaimerFooter(_ text: String) -> some View {
        Text(text)
            .font(DesignTypography.caption())
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, DesignTokens.spaceL)
    }
}