import AppKit
import SwiftUI
import KangChargeCore
import KangChargeUI

struct ConnectionForm: View {
    @EnvironmentObject private var store: ChargerStore
    @State private var address = AppConfig.serverURL?.absoluteString ?? ""
    @State private var nickname = AppConfig.customDeviceName ?? ""
    @State private var connecting = false
    @State private var error: String?
    @State private var extractedHint: String?
    var submitTitle = String(localized: "Connect")

    private var url: URL? { AppConfig.validatedServerURL(address) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(String(localized: "MCP Server URL"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        pasteFromClipboard()
                    } label: {
                        Label(String(localized: "Paste"), systemImage: "doc.on.clipboard")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help(String(localized: "Paste and auto-extract the MCP server URL from your clipboard"))
                }

                TextField(String(localized: "Paste CANDYSIGN MCP text or https://…/sse"), text: $address, axis: .vertical)
                    .lineLimit(2...3)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.callout, design: .monospaced))
                    .accessibilityIdentifier("serverURL")
                    .onChange(of: address) { _, newValue in
                        if let extracted = AppConfig.extractMCPInput(from: newValue), extracted.extractedFromText {
                            address = extracted.url.absoluteString
                            if nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                               let suggested = extracted.suggestedNickname {
                                nickname = suggested
                            }
                            extractedHint = String(localized: "Extracted MCP server URL automatically.")
                            error = nil
                        }
                    }

                if let extractedHint {
                    Label(extractedHint, systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(KCStyle.charging)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(String(localized: "Nickname (optional)"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                TextField(String(localized: "e.g. Desk Charger"), text: $nickname)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("nickname")
            }

            if let error {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(KCStyle.hot)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button {
                    guard let url else { return }
                    connecting = true
                    error = nil
                    Task {
                        defer { connecting = false }
                        do {
                            try await store.connect(to: url, nickname: nickname)
                            store.show(String(localized: "Connected to \(store.deviceName)"), isError: false)
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if connecting { ProgressView().controlSize(.small) }
                        Text(connecting ? String(localized: "Connecting…") : submitTitle)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(url == nil || connecting)
                .keyboardShortcut(.defaultAction)

                Spacer()
            }
        }
    }

    private func pasteFromClipboard() {
        guard let raw = NSPasteboard.general.string(forType: .string),
              !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            error = String(localized: "Clipboard is empty.")
            extractedHint = nil
            return
        }
        if let extracted = AppConfig.extractMCPInput(from: raw) {
            address = extracted.url.absoluteString
            if nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let suggested = extracted.suggestedNickname {
                nickname = suggested
            }
            extractedHint = extracted.extractedFromText
                ? String(localized: "Extracted MCP server URL from copied text.")
                : String(localized: "Pasted MCP server URL.")
            error = nil
        } else {
            address = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            extractedHint = nil
            error = String(localized: "Couldn't find an MCP server URL ending in /sse in the clipboard.")
        }
    }
}

struct SetupView: View {
    @EnvironmentObject private var store: ChargerStore

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("SugarWatt")
                            .font(.title.weight(.semibold))
                        Text(String(localized: "Connect your CANDYSIGN CoCan charger over MCP."))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    SetupStepRow(index: 1, text: String(localized: "Open the CANDYSIGN app and locate your charger's MCP settings."))
                    SetupStepRow(index: 2, text: String(localized: "Tap Copy in the MCP panel — you can copy the entire prompt text as-is."))
                    SetupStepRow(index: 3, text: String(localized: "Click Paste below. SugarWatt extracts the /sse URL automatically and verifies once."))
                }

                ConnectionForm()

                Divider()

                HStack {
                    Label(String(localized: "Stored locally only. Never uploaded."), systemImage: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(String(localized: "Try Sample Data")) {
                        store.loadDemo()
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }

                Text("Unofficial app, not affiliated with CANDYSIGN. Port and mode controls act on real hardware; use them at your own risk. By connecting, you agree to the [Terms of Use](https://sugarwatt.levicraft.app/terms/) and [Privacy Policy](https://sugarwatt.levicraft.app/privacy/).")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
            )
            .frame(maxWidth: 480)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

struct SetupStepRow: View {
    let index: Int
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(index)")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 18)
                .background(Circle().fill(Color.primary.opacity(0.08)))
            Text(text)
                .font(.callout)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
