import BabyNurseryWatchCore
import SwiftUI

struct AddItemView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step: AddStep = .category
    @State private var category: ItemCategory = .formula
    @State private var brand = ""
    @State private var productName = ""
    @State private var modelOrUPC = ""
    @State private var notes = ""
    @State private var showScanner = false
    @State private var isLookingUpBarcode = false
    @State private var bannerMessage: String?

    enum AddStep {
        case category
        case details
    }

    private var canScan: Bool {
        category == .babyFood || category == .formula
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .category:
                    categoryStep
                case .details:
                    detailsStep
                }
            }
            .navigationTitle(step == .category ? "Add item" : "Item details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showScanner) {
                BarcodeScannerContainerView { code in
                    Task { await applyBarcode(code) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let bannerMessage {
                    Text(bannerMessage)
                        .font(DesignTypography.caption())
                        .foregroundStyle(DesignColors.terracotta)
                        .frame(maxWidth: .infinity)
                        .padding(DesignTokens.spaceM)
                        .background(DesignColors.terracotta.opacity(0.12))
                        .accessibilityLabel(bannerMessage)
                }
            }
        }
    }

    private var categoryStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.spaceL) {
                Text("What are you tracking?")
                    .font(DesignTypography.title())
                    .padding(.horizontal, DesignTokens.spaceL)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DesignTokens.spaceM) {
                    ForEach(Array(ItemCategory.allCases.enumerated()), id: \.element) { index, value in
                        Button {
                            category = value
                            if reduceMotion {
                                step = .details
                            } else {
                                withAnimation(DesignMotion.playfulSpring) {
                                    step = .details
                                }
                            }
                            HapticFeedback.lightImpact()
                        } label: {
                            VStack(spacing: DesignTokens.spaceS) {
                                Image(systemName: icon(for: value))
                                    .font(.title2)
                                    .foregroundStyle(DesignColors.sage)
                                Text(value.displayName)
                                    .font(DesignTypography.body().weight(.medium))
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget * 2)
                            .padding(DesignTokens.spaceM)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                                    .fill(DesignColors.card)
                                    .shadow(color: DesignColors.playfulShadow, radius: 4, y: 2)
                            )
                        }
                        .buttonStyle(.plain)
                        .staggeredAppear(index: index)
                    }
                }
                .padding(.horizontal, DesignTokens.spaceL)
            }
            .padding(.top, DesignTokens.spaceM)
        }
        .background(DesignColors.cream)
    }

    private var detailsStep: some View {
        Form {
            if canScan {
                Section {
                    Button {
                        showScanner = true
                    } label: {
                        Label("Scan barcode", systemImage: "barcode.viewfinder")
                            .font(DesignTypography.body())
                    }
                    .frame(minHeight: DesignTokens.minTapTarget)

                    if isLookingUpBarcode {
                        HStack(spacing: DesignTokens.spaceS) {
                            ProgressView()
                            Text("Looking up product…")
                                .font(DesignTypography.caption())
                        }
                        .accessibilityLabel("Looking up product")
                    }
                } footer: {
                    Text("Optional—pre-fills brand and name from Open Food Facts.")
                        .font(DesignTypography.caption())
                }
            }

            Section("Details") {
                TextField("Brand", text: $brand)
                TextField("Product name", text: $productName)
                TextField("Model / UPC (optional)", text: $modelOrUPC)
                TextField("Notes (optional)", text: $notes)
            }

            Section {
                Text(category.displayName)
                    .font(DesignTypography.body())
            } header: {
                Text("Category")
            }
        }
        .scrollContentBackground(.hidden)
        .background(DesignColors.cream)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
                .foregroundStyle(DesignColors.steelBlue)
        }
        if step == .details {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .fontWeight(.semibold)
                    .foregroundStyle(DesignColors.sage)
                    .disabled(brand.trimmingCharacters(in: .whitespaces).isEmpty
                        || productName.trimmingCharacters(in: .whitespaces).isEmpty
                        || isLookingUpBarcode)
            }
        }
    }

    private func icon(for category: ItemCategory) -> String {
        switch category {
        case .formula: "drop.fill"
        case .babyFood: "carrot.fill"
        case .bottle: "cup.and.saucer.fill"
        case .gear: "chair.lounge.fill"
        case .other: "shippingbox.fill"
        }
    }

    private func save() {
        let item = NurseryItem(
            category: category,
            brand: brand.trimmingCharacters(in: .whitespaces),
            productName: productName.trimmingCharacters(in: .whitespaces),
            modelOrUPC: modelOrUPC.isEmpty ? nil : modelOrUPC,
            notes: notes.isEmpty ? nil : notes
        )
        do {
            try appState.addItem(item)
            dismiss()
        } catch {
            bannerMessage = error.localizedDescription
        }
    }

    private func applyBarcode(_ code: String) async {
        isLookingUpBarcode = true
        defer { isLookingUpBarcode = false }
        modelOrUPC = code
        do {
            let resolved = try await OpenFoodFactsClient().lookup(barcode: code)
            brand = resolved.brand
            productName = resolved.name
            bannerMessage = nil
            HapticFeedback.success()
        } catch {
            bannerMessage = "Barcode saved. Enter brand and product name if lookup didn't find a match."
        }
    }
}