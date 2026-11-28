import SwiftUI
import VisionKit

struct BarcodeScannerContainerView: View {
    @Environment(\.dismiss) private var dismiss
    let onCode: (String) -> Void

    @State private var manualCode = ""
    @State private var showManualEntry = false

    private var canUseCamera: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        NavigationStack {
            Group {
                if canUseCamera && !showManualEntry {
                    ZStack(alignment: .bottom) {
                        BarcodeScannerView { code in
                            submit(code)
                        }
                        .ignoresSafeArea()

                        Button("Enter barcode manually") {
                            showManualEntry = true
                        }
                        .font(DesignTypography.caption())
                        .padding(DesignTokens.spaceM)
                        .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget)
                        .background(.ultraThinMaterial)
                    }
                } else {
                    manualEntryView
                }
            }
            .navigationTitle("Scan barcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(DesignColors.steelBlue)
                }
                if canUseCamera && showManualEntry {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Use camera") {
                            showManualEntry = false
                        }
                    }
                }
            }
        }
    }

    private var manualEntryView: some View {
        VStack(spacing: DesignTokens.spaceXL) {
            Image(systemName: "barcode.viewfinder")
                .font(.system(size: 44))
                .foregroundStyle(DesignColors.sage)

            VStack(spacing: DesignTokens.spaceS) {
                Text("Enter barcode")
                    .font(DesignTypography.title())
                Text(
                    canUseCamera
                        ? "Type the UPC if the label is hard to scan."
                        : "The simulator has no camera. Use a physical iPhone to scan, or type the UPC from the package."
                )
                .font(DesignTypography.body())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DesignTokens.spaceL)
            }

            TextField("UPC / EAN (8–13 digits)", text: $manualCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .font(DesignTypography.body())
                .padding(DesignTokens.spaceM)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                        .fill(DesignColors.card)
                )
                .padding(.horizontal, DesignTokens.spaceL)
                .accessibilityLabel("Barcode digits")

            Button("Look up product") {
                submit(manualCode)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignColors.sage)
            .frame(minHeight: DesignTokens.minTapTarget)
            .disabled(!isValidBarcode(manualCode))

            Spacer()
        }
        .padding(.top, DesignTokens.spaceXXL)
        .background(DesignColors.cream)
    }

    private func submit(_ raw: String) {
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidBarcode(code) else { return }
        HapticFeedback.lightImpact()
        onCode(code)
        dismiss()
    }

    private func isValidBarcode(_ code: String) -> Bool {
        let digits = code.filter(\.isNumber)
        return (8 ... 13).contains(digits.count)
    }
}