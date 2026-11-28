import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showPaywall = false
    @State private var exportURL: URL?
    @State private var showShare = false
    @State private var notificationsOn = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.spaceL) {
                    settingsCard(title: "Plan") {
                        LabeledContent("Status") {
                            Text(appState.isPro ? "Pro" : appState.itemsUsedSummary)
                                .foregroundStyle(.secondary)
                        }
                        Button("Manage subscription") { showPaywall = true }
                            .frame(minHeight: DesignTokens.minTapTarget, alignment: .leading)
                    }

                    settingsCard(title: "Notifications") {
                        Toggle("Recall alerts", isOn: $notificationsOn)
                            .onChange(of: notificationsOn) { _, newValue in
                                appState.notificationsOptIn = newValue
                                UserDefaults.standard.set(newValue, forKey: "bnw.notifications.optin")
                                if newValue {
                                    Task { await requestNotifications() }
                                    HapticFeedback.lightImpact()
                                }
                            }
                        Text("We'll notify you when Pro background alerts are enabled for your account.")
                            .font(DesignTypography.caption())
                            .foregroundStyle(.secondary)
                    }

                    if appState.isPro {
                        settingsCard(title: "Daycare export") {
                            Button {
                                if let url = PDFExportService.exportDaycareList(items: appState.itemsWithStatus) {
                                    exportURL = url
                                    showShare = true
                                    HapticFeedback.success()
                                }
                            } label: {
                                Label("Export PDF list", systemImage: "doc.richtext")
                                    .frame(maxWidth: .infinity, minHeight: DesignTokens.minTapTarget, alignment: .leading)
                            }
                        }
                    }

                    settingsCard(title: "About") {
                        Text("Baby & Nursery Watch compares your saved items to public FDA and CPSC data. We are not affiliated with any government agency.")
                            .font(DesignTypography.caption())
                            .foregroundStyle(.secondary)
                        HStack(spacing: DesignTokens.spaceM) {
                            Link("Privacy Policy", destination: AppLegalLinks.privacyPolicy)
                            Link("Terms of Use", destination: AppLegalLinks.termsOfUse)
                        }
                        .font(DesignTypography.caption())
                        .foregroundStyle(DesignColors.steelBlue)
                        Text("Version 1.0")
                            .font(DesignTypography.caption())
                            .foregroundStyle(.tertiary)
                            #if DEBUG
                            .onLongPressGesture(minimumDuration: 1.5) {
                                appState.showDeveloperSettings = true
                                HapticFeedback.lightImpact()
                            }
                            #endif
                    }

                    #if DEBUG
                    if appState.showDeveloperSettings {
                        settingsCard(title: "Developer") {
                            TextField("Worker base URL", text: Binding(
                                get: { appState.backendBaseURL },
                                set: { appState.saveBackendURL($0) }
                            ))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(DesignTypography.body())
                        }
                    }
                    #endif
                }
                .padding(DesignTokens.spaceL)
            }
            .background(DesignColors.cream)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(DesignColors.sage)
                }
            }
            .onAppear { notificationsOn = appState.notificationsOptIn }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showShare) {
                if let exportURL { ShareSheet(items: [exportURL]) }
            }
        }
    }

    @ViewBuilder
    private func settingsCard(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
            Text(title)
                .font(DesignTypography.title())
            content()
        }
        .padding(DesignTokens.spaceL)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.radiusL)
                .fill(DesignColors.card)
                .shadow(color: DesignColors.playfulShadow, radius: 4, y: 2)
        )
        .accessibilityElement(children: .contain)
    }

    private func requestNotifications() async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        await MainActor.run {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}