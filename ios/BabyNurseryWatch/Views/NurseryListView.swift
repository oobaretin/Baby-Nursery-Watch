import BabyNurseryWatchCore
import SwiftUI

struct NurseryListView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NurseryListContent(appState: appState, reduceMotion: reduceMotion)
    }
}

private struct NurseryListContent: View {
    @EnvironmentObject private var appState: AppState
    @State private var viewModel: NurseryViewModel
    @Namespace private var heroNamespace
    @State private var emptyStateBounce = 0
    let reduceMotion: Bool

    init(appState: AppState, reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        _viewModel = State(initialValue: NurseryViewModel(appState: appState))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Group {
                    if viewModel.isEmpty {
                        nurseryEmptyState
                    } else {
                        nurseryList
                    }
                }
                .background(DesignColors.cream)
            }
            .navigationTitle("Nursery")
            .navigationBarTitleDisplayMode(.large)
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom) {
                PrimaryActionBar(
                    primaryTitle: "Check recalls",
                    primaryIcon: "arrow.triangle.2.circlepath",
                    primaryDisabled: viewModel.isChecking || viewModel.isEmpty,
                    onPrimary: viewModel.checkRecalls,
                    secondaryTitle: "Add item",
                    secondaryIcon: "plus.circle.fill",
                    onSecondary: viewModel.addTapped
                )
            }
            .safeAreaInset(edge: .top) {
                if viewModel.isChecking {
                    checkProgressBanner
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : DesignMotion.gentleSpring, value: viewModel.isChecking)
            .sheet(isPresented: $viewModel.showAdd) {
                AddItemView()
            }
            .sheet(isPresented: $viewModel.showPaywall) {
                PaywallView()
            }
            .sheet(isPresented: $viewModel.showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $appState.shouldPresentFirstAdd, onDismiss: {
                appState.shouldPresentFirstAdd = false
            }) {
                AddItemView()
            }
            .alert("Check failed", isPresented: Binding(
                get: { appState.checkError != nil },
                set: { if !$0 { appState.checkError = nil } }
            )) {
                Button("Try again") { viewModel.checkRecalls() }
                Button("OK", role: .cancel) {}
            } message: {
                Text(appState.checkError ?? "")
            }
        }
        .successPulse($viewModel.successPulse)
    }

    private var nurseryList: some View {
        ScrollView {
            VStack(spacing: DesignTokens.spaceL) {
                nurserySummaryHeader
                    .successPulse($viewModel.successPulse)

                LazyVStack(spacing: DesignTokens.spaceS) {
                    ForEach(Array(viewModel.rows.enumerated()), id: \.element.id) { index, row in
                        NavigationLink {
                            NurseryItemDetailView(row: row, namespace: heroNamespace)
                        } label: {
                            NurseryRowCard(row: row, namespace: heroNamespace)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if let index = viewModel.rows.firstIndex(where: { $0.id == row.id }) {
                                Button(role: .destructive) {
                                    viewModel.delete(at: IndexSet(integer: index))
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.96)),
                                removal: .opacity
                            )
                        )
                        .animation(DesignMotion.stagger(index, reduceMotion: reduceMotion), value: viewModel.rows.count)
                    }
                }
            }
            .padding(.horizontal, DesignTokens.spaceL)
            .padding(.bottom, DesignTokens.spaceXXL)
        }
        .refreshable {
            viewModel.checkRecalls()
        }
    }

    private var nurserySummaryHeader: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            HStack {
                Label(viewModel.itemsSummary, systemImage: "tray.full")
                    .font(DesignTypography.caption())
                    .foregroundStyle(.secondary)
                Spacer()
                if let last = viewModel.lastChecked {
                    Text("Checked \(last.formatted(date: .abbreviated, time: .shortened))")
                        .font(DesignTypography.caption())
                        .foregroundStyle(DesignColors.steelBlue)
                }
            }

            if viewModel.reviewCount > 0 {
                Label(
                    "\(viewModel.reviewCount) need review",
                    systemImage: "exclamationmark.circle.fill"
                )
                .font(DesignTypography.body().weight(.semibold))
                .foregroundStyle(DesignColors.terracotta)
                .symbolEffect(.bounce, value: viewModel.reviewCount)
            } else {
                HStack(spacing: DesignTokens.spaceS) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(DesignColors.sage)
                        .contentTransition(.symbolEffect(.replace))
                    Text("All clear from your last check")
                        .font(DesignTypography.body())
                        .foregroundStyle(DesignColors.sage)
                }
            }
        }
        .padding(DesignTokens.spaceL)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                .fill(DesignColors.card)
                .shadow(color: DesignColors.playfulShadow, radius: 6, y: 2)
        )
    }

    private var nurseryEmptyState: some View {
        VStack(spacing: DesignTokens.spaceXL) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 56))
                .foregroundStyle(DesignColors.sage)
                .symbolEffect(.bounce, value: emptyStateBounce)

            Text("Build your nursery list")
                .font(DesignTypography.hero())

            Text("Add formula, baby food, bottles, or gear. We'll check them against FDA and CPSC recalls.")
                .font(DesignTypography.body())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                viewModel.addTapped()
            } label: {
                Text("Add your first item")
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignColors.sage)
        }
        .padding(DesignTokens.spaceXL)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            guard !reduceMotion else { return }
            emptyStateBounce += 1
        }
    }

    private var checkProgressBanner: some View {
        HStack(spacing: DesignTokens.spaceM) {
            ProgressView()
            Text("Checking FDA & CPSC…")
                .font(DesignTypography.body())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.spaceM)
        .padding(.horizontal, DesignTokens.spaceL)
        .background(.ultraThinMaterial)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                viewModel.showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(DesignColors.steelBlue)
            }
            .frame(minWidth: DesignTokens.minTapTarget, minHeight: DesignTokens.minTapTarget)
        }
    }
}

struct StatusChip: View {
    let status: NurseryItemStatus
    let confidence: MatchConfidence?

    var body: some View {
        let label = status == .clear ? "Clear" : "Review"
        let color: Color = {
            if status == .clear { return DesignColors.sage }
            return confidence == .strong ? DesignColors.strongAlert : DesignColors.terracotta
        }()
        Text(label)
            .font(DesignTypography.caption().weight(.bold))
            .padding(.horizontal, DesignTokens.spaceM)
            .padding(.vertical, DesignTokens.spaceS)
            .background(color.opacity(0.18))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}