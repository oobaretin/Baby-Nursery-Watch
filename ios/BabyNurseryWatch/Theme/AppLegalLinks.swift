import SwiftUI

enum AppLegalLinks {
    static let privacyPolicy = URL(string: "https://github.com/oobaretin/Baby-Nursery-Watch/blob/main/docs/PRIVACY.md")!
    static let termsOfUse = URL(string: "https://github.com/oobaretin/Baby-Nursery-Watch/blob/main/docs/TERMS.md")!
}

struct LegalFooterLinks: View {
    var body: some View {
        HStack(spacing: DesignTokens.spaceM) {
            Link("Privacy Policy", destination: AppLegalLinks.privacyPolicy)
            Text("·")
                .foregroundStyle(.tertiary)
            Link("Terms of Use", destination: AppLegalLinks.termsOfUse)
        }
        .font(DesignTypography.caption())
        .foregroundStyle(DesignColors.steelBlue)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DesignTokens.spaceL)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens in Safari")
    }
}