import Foundation
import Combine

/// Observable, `UserDefaults`-backed app preferences.
public final class SettingsStore: ObservableObject {
    public static let minAmplitudeDB = -80.0
    public static let maxAmplitudeDB = -50.0

    private let defaults: UserDefaults

    @Published public var enabled: Bool {
        didSet { defaults.set(enabled, forKey: K.enabled) }
    }
    @Published public var mode: KeepAliveMode {
        didSet { defaults.set(mode.rawValue, forKey: K.mode) }
    }
    @Published public var amplitudeDB: Double {
        didSet {
            let clamped = min(Self.maxAmplitudeDB, max(Self.minAmplitudeDB, amplitudeDB))
            if clamped != amplitudeDB { amplitudeDB = clamped; return }
            defaults.set(amplitudeDB, forKey: K.amplitudeDB)
        }
    }
    @Published public var launchAtLogin: Bool {
        didSet { defaults.set(launchAtLogin, forKey: K.launchAtLogin) }
    }
    @Published public var quietHoursEnabled: Bool {
        didSet { defaults.set(quietHoursEnabled, forKey: K.quietHoursEnabled) }
    }
    @Published public var quietStartMinute: Int {
        didSet { defaults.set(quietStartMinute, forKey: K.quietStart) }
    }
    @Published public var quietEndMinute: Int {
        didSet { defaults.set(quietEndMinute, forKey: K.quietEnd) }
    }
    @Published public var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: K.language) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.enabled = defaults.object(forKey: K.enabled) as? Bool ?? false
        self.mode = KeepAliveMode(rawValue: defaults.string(forKey: K.mode) ?? "") ?? .ultraLow
        let amp = defaults.object(forKey: K.amplitudeDB) as? Double ?? -70
        self.amplitudeDB = min(Self.maxAmplitudeDB, max(Self.minAmplitudeDB, amp))
        self.launchAtLogin = defaults.object(forKey: K.launchAtLogin) as? Bool ?? false
        self.quietHoursEnabled = defaults.object(forKey: K.quietHoursEnabled) as? Bool ?? false
        self.quietStartMinute = defaults.object(forKey: K.quietStart) as? Int ?? 0
        self.quietEndMinute = defaults.object(forKey: K.quietEnd) as? Int ?? 480
        self.language = AppLanguage(rawValue: defaults.string(forKey: K.language) ?? "") ?? .english
    }

    private enum K {
        static let enabled = "enabled"
        static let mode = "mode"
        static let amplitudeDB = "amplitudeDB"
        static let launchAtLogin = "launchAtLogin"
        static let quietHoursEnabled = "quietHoursEnabled"
        static let quietStart = "quietStartMinute"
        static let quietEnd = "quietEndMinute"
        static let language = "language"
    }
}
