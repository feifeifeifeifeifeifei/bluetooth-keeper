import SwiftUI
import AppKit

/// The popover shown from the menu-bar icon: status, the main toggle, preview, settings, quit.
public struct MenuContentView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var monitor: OutputDeviceMonitor
    @Environment(\.openSettings) private var openSettings

    public init() {}

    private var l: L10n { L10n(language: settings.language) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(coordinator.isKeepingAlive ? Color.green : Color.secondary)
                    .frame(width: 8, height: 8)
                Text(statusText).font(.headline)
            }
            Text(outputText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Divider()

            Toggle(l.t(.keepAwake), isOn: $settings.enabled)
                .toggleStyle(.switch)

            Button {
                coordinator.engine.previewOnce()
            } label: {
                Label(l.t(.previewSound), systemImage: "speaker.wave.2")
            }
            .buttonStyle(.borderless)

            Divider()

            HStack {
                Button(l.t(.settings)) { openSettings() }
                Spacer()
                Button(l.t(.quit)) { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(12)
        .frame(width: 264)
    }

    private var statusText: String {
        if !settings.enabled { return l.t(.statusOff) }
        return coordinator.isKeepingAlive ? l.t(.statusKeeping) : l.t(.statusIdleNotBluetooth)
    }

    private var outputText: String {
        guard let name = monitor.deviceName else { return l.t(.noOutput) }
        return monitor.isBluetooth
            ? "\(l.t(.outputLabel)): \(name) (\(l.t(.bluetoothTag)))"
            : "\(l.t(.outputLabel)): \(name)"
    }
}
