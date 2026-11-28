import SwiftUI

private struct OnboardingPhase: Equatable {
    let title: String
    let body: String
    let symbol: String
}

struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step = 0

    private let phases: [OnboardingPhase] = [
        OnboardingPhase(
            title: "One calm place for recalls",
            body: "Track formula, baby food, bottles, and nursery gear. We compare your list to public FDA and CPSC notices.",
            symbol: "heart.text.square.fill"
        ),
        OnboardingPhase(
            title: "Possible matches first",
            body: "We label hits as Possible or Strong so you review official sources before reacting—never panic by default.",
            symbol: "questionmark.circle.fill"
        ),
        OnboardingPhase(
            title: "Add, then check",
            body: "After you add an item, we run a recall check automatically. Pull to refresh anytime.",
            symbol: "arrow.triangle.2.circlepath"
        ),
    ]

    var body: some View {
        VStack(spacing: DesignTokens.spaceXL) {
            Image("BrandLogoStacked")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 100)
                .padding(.horizontal, DesignTokens.spaceXXL)
                .padding(.top, DesignTokens.spaceL)

            Group {
                if reduceMotion {
                    onboardingStage(phases[step])
                } else {
                    PhaseAnimator(phases.indices, trigger: step) { index in
                        onboardingStage(phases[index])
                    } animation: { _ in
                        DesignMotion.playfulSpring
                    }
                }
            }
            .frame(minHeight: 220)

            pageIndicator

            Button(action: advance) {
                Text(step >= phases.count - 1 ? "Add your first item" : "Continue")
                    .font(DesignTypography.body().weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignColors.sage)
            .padding(.horizontal, DesignTokens.spaceL)

            Text("Informational only—not medical feeding advice.")
                .font(DesignTypography.caption())
                .foregroundStyle(.secondary)
                .padding(.bottom, DesignTokens.spaceL)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignColors.cream)
    }

    private var pageIndicator: some View {
        HStack(spacing: DesignTokens.spaceS) {
            ForEach(phases.indices, id: \.self) { index in
                Circle()
                    .fill(index == step ? DesignColors.sage : DesignColors.sage.opacity(0.25))
                    .frame(width: index == step ? 10 : 8, height: index == step ? 10 : 8)
                    .animation(reduceMotion ? nil : DesignMotion.gentleSpring, value: step)
            }
        }
        .accessibilityLabel("Step \(step + 1) of \(phases.count)")
    }

    private func advance() {
        if step < phases.count - 1 {
            step += 1
            HapticFeedback.lightImpact()
        } else {
            HapticFeedback.success()
            appState.completeOnboarding(optInNotifications: false)
        }
    }

    private func onboardingStage(_ phase: OnboardingPhase) -> some View {
        VStack(spacing: DesignTokens.spaceL) {
            Group {
                if reduceMotion {
                    Image(systemName: phase.symbol)
                } else {
                    Image(systemName: phase.symbol)
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.bounce, value: phase.title)
                }
            }
            .font(.system(size: 48))
            .foregroundStyle(DesignColors.sage)

            Text(phase.title)
                .font(DesignTypography.hero())
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.85)

            Text(phase.body)
                .font(DesignTypography.body())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DesignTokens.spaceL)
        }
        .padding(DesignTokens.spaceL)
        .accessibilityElement(children: .combine)
    }
}