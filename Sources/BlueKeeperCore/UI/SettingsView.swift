import SwiftUI

/// The Settings window: sound mode, strength, launch-at-login, quiet hours, language.
public struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var coordinator: AppCoordinator
    @State private var loginError: String?

    public init() {}

    private var l: L10n { L10n(language: settings.language) }

    public var body: some View {
        Form {
            Picker(l.t(.soundMode), selection: $settings.mode) {
                Text(l.t(.modeUltraLow)).tag(KeepAliveMode.ultraLow)
                Text(l.t(.modeSilent)).tag(KeepAliveMode.silent)
            }
            .pickerStyle(.radioGroup)

            VStack(alignment: .leading, spacing: 4) {
                Text(l.t(.strength))
                HStack {
                    Text(l.t(.softer)).font(.caption).foregroundStyle(.secondary)
                    Slider(value: $settings.amplitudeDB,
                           in: SettingsStore.minAmplitudeDB...SettingsStore.maxAmplitudeDB)
                        .disabled(settings.mode == .silent)
                    Text(l.t(.louder)).font(.caption).foregroundStyle(.secondary)
                    Button(l.t(.previewSound)) { coordinator.engine.previewOnce() }
                }
            }

            Divider()

            Toggle(l.t(.launchAtLogin), isOn: Binding(
                get: { settings.launchAtLogin },
                set: { newValue in
                    do {
                        try LoginItemManager.setEnabled(newValue)
                        settings.launchAtLogin = newValue
                        loginError = nil
                    } catch {
                        loginError = "\(l.t(.loginItemError)): \(error.localizedDescription)"
                    }
                }
            ))
            if let loginError {
                Text(loginError).font(.caption).foregroundStyle(.red)
            }

            Toggle(l.t(.quietHours), isOn: $settings.quietHoursEnabled)
            if settings.quietHoursEnabled {
                HStack {
                    DatePicker("", selection: minuteBinding(\.quietStartMinute),
                               displayedComponents: .hourAndMinute).labelsHidden()
                    Text("→")
                    DatePicker("", selection: minuteBinding(\.quietEndMinute),
                               displayedComponents: .hourAndMinute).labelsHidden()
                }
            }

            Divider()

            Picker(l.t(.language), selection: $settings.language) {
                ForEach(AppLanguage.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
        }
        .padding(20)
        .frame(width: 400)
    }

    /// Bridges an `Int` minute-of-day setting to a `Date` for `DatePicker`.
    private func minuteBinding(_ keyPath: ReferenceWritableKeyPath<SettingsStore, Int>) -> Binding<Date> {
        Binding<Date>(
            get: {
                let m = settings[keyPath: keyPath]
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
            },
            set: { newDate in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings[keyPath: keyPath] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }
}
