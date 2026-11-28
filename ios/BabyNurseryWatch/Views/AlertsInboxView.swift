import BabyNurseryWatchCore
import SwiftUI

struct AlertsInboxView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        AlertsInboxContent(appState: appState, reduceMotion: reduceMotion)
    }
}

private struct AlertsInboxContent: View {
    @State private var viewModel: AlertsViewModel
    @State private var emptyAlertsBounce = 0
    let reduceMotion: Bool

    init(appState: AppState, reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        _viewModel = State(initialValue: AlertsViewModel(appState: appState))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignColors.cream.ignoresSafeArea()

                if viewModel.isEmpty {
                    emptyAlerts
                } else {
                    alertsScroll
                }
            }
            .navigationTitle("Alerts")
            .navigationBarTitleDisplayMode(.large)
            .overlay(alignment: .center) {
                if viewModel.isChecking {
                    VStack(spacing: DesignTokens.spaceS) {
                        ProgressView()
                        Text("Updating alerts…")
                            .font(DesignTypography.caption())
                    }
                    .padding(DesignTokens.spaceL)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusM))
                    .accessibilityLabel("Updating alerts")
                }
            }
        }
        .successPulse($viewModel.successPulse)
    }

    private var alertsScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.spaceL) {
                if viewModel.possibleCount > 0 {
                    possibleBanner
                        .cautionRevealMask()
                        .staggeredAppear(index: 0)
                }

                if let last = viewModel.lastChecked {
                    Text("Based on check \(last.formatted(date: .abbreviated, time: .shortened))")
                        .font(DesignTypography.caption())
                        .foregroundStyle(.secondary)
                        .staggeredAppear(index: 1)
                }

                LazyVStack(spacing: DesignTokens.spaceM) {
                    ForEach(Array(viewModel.matches.enumerated()), id: \.element.id) { index, match in
                        NavigationLink {
                            AlertDetailView(match: match)
                        } label: {
                            AlertRowCard(match: match)
                        }
                        .buttonStyle(.plain)
                        .staggeredAppear(index: index + 2)
                    }
                }
            }
            .padding(DesignTokens.spaceL)
            .padding(.bottom, DesignTokens.spaceXXL)
        }
        .refreshable {
            viewModel.refresh()
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.hasItems {
                PrimaryActionBar(
                    primaryTitle: "Refresh checks",
                    primaryIcon: "arrow.triangle.2.circlepath",
                    primaryDisabled: viewModel.isChecking,
                    onPrimary: viewModel.refresh
                )
            }
        }
    }

    private var possibleBanner: some View {
        HStack(alignment: .top, spacing: DesignTokens.spaceM) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(DesignColors.terracotta)
                .symbolEffect(.pulse, options: .repeating.speed(0.4))
            VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
                Text("\(viewModel.possibleCount) possible \(viewModel.possibleCount == 1 ? "match" : "matches")")
                    .font(DesignTypography.title())
                Text("These are cautious flags—not confirmed recalls. Open each alert and compare with the official notice.")
                    .font(DesignTypography.caption())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(DesignTokens.spaceL)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                .fill(DesignColors.terracotta.opacity(0.12))
        )
        .accessibilityElement(children: .combine)
    }

    private var emptyAlerts: some View {
        VStack(spacing: DesignTokens.spaceXL) {
            Image(systemName: "bell.slash.fill")
                .font(.system(size: 52))
                .foregroundStyle(DesignColors.steelBlue)
                .symbolEffect(.bounce, value: emptyAlertsBounce)

            Text("No alerts yet")
                .font(DesignTypography.hero())

            Text("Add nursery items on the Nursery tab. We'll compare them to FDA and CPSC notices when you check or after you add.")
                .font(DesignTypography.body())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if viewModel.hasItems {
                Button {
                    viewModel.refresh()
                } label: {
                    Text("Run first check")
                        .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
                }
                .buttonStyle(.borderedProminent)
                .tint(DesignColors.sage)
                .disabled(viewModel.isChecking)
            }
        }
        .padding(DesignTokens.spaceXL)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            guard !reduceMotion else { return }
            emptyAlertsBounce += 1
        }
    }
}