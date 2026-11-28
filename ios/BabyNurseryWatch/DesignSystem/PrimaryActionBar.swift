import SwiftUI

struct PrimaryActionBar: View {
    let primaryTitle: String
    let primaryIcon: String
    var primaryDisabled: Bool = false
    let onPrimary: () -> Void
    var secondaryTitle: String?
    var secondaryIcon: String?
    var onSecondary: (() -> Void)?

    var body: some View {
        HStack(spacing: DesignTokens.spaceM) {
            if let secondaryTitle, let onSecondary {
                Button(action: onSecondary) {
                    Label(secondaryTitle, systemImage: secondaryIcon ?? "plus")
                        .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
                }
                .buttonStyle(.bordered)
                .tint(DesignColors.sage)
            }

            Button(action: onPrimary) {
                Label(primaryTitle, systemImage: primaryIcon)
                    .font(DesignTypography.body().weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignColors.sage)
            .disabled(primaryDisabled)
        }
        .padding(.horizontal, DesignTokens.spaceL)
        .padding(.vertical, DesignTokens.spaceM)
        .background(.ultraThinMaterial)
        .accessibilityElement(children: .contain)
    }
}