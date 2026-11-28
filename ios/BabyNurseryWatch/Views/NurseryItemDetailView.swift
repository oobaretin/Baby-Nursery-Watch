import BabyNurseryWatchCore
import SwiftUI

struct NurseryItemDetailView: View {
    @EnvironmentObject private var appState: AppState
    let row: NurseryItemWithStatus
    var namespace: Namespace.ID?

    private var itemMatches: [RecallMatch] {
        appState.activeMatches(for: row.item.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.spaceXL) {
                VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
                    Text(row.item.brand)
                        .font(DesignTypography.hero())
                        .optionalMatchedGeometry(id: "brand-\(row.id)", in: namespace)
                    Text(row.item.productName)
                        .font(DesignTypography.body())
                        .foregroundStyle(.secondary)
                    Text(row.item.category.displayName)
                        .font(DesignTypography.caption())
                        .foregroundStyle(DesignColors.steelBlue)
                    StatusChip(status: row.status, confidence: row.highestConfidence)
                }
                .padding(DesignTokens.spaceL)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                        .fill(DesignColors.card)
                        .optionalMatchedGeometry(id: "card-\(row.id)", in: namespace)
                )

                if let model = row.item.modelOrUPC, !model.isEmpty {
                    detailSection(title: "Identifier", text: model)
                }

                if let notes = row.item.notes, !notes.isEmpty {
                    detailSection(title: "Notes", text: notes)
                }

                VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
                    Text("Recall matches")
                        .font(DesignTypography.title())
                    if itemMatches.isEmpty {
                        Text("No active matches for this item.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(itemMatches) { match in
                            NavigationLink {
                                AlertDetailView(match: match)
                            } label: {
                                AlertRowCard(match: match)
                            }
                        }
                    }
                }
            }
            .padding(DesignTokens.spaceL)
        }
        .background(DesignColors.cream)
        .navigationTitle("Item detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await appState.runRecallCheck(force: true) }
                } label: {
                    Label("Check", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(appState.isCheckingRecalls)
            }
        }
    }

    private func detailSection(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceS) {
            Text(title)
                .font(DesignTypography.title())
            Text(text)
                .font(DesignTypography.body())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension View {
    @ViewBuilder
    func optionalMatchedGeometry(id: String, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            matchedGeometryEffect(id: id, in: namespace)
        } else {
            self
        }
    }
}