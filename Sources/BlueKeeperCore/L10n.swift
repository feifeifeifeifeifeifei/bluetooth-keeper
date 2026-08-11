import Foundation

/// UI language, independent of the system locale so the user can force a choice.
public enum AppLanguage: String, CaseIterable, Codable {
    case english = "en"
    case chinese = "zh"

    public var displayName: String {
        switch self {
        case .english: return "English"
        case .chinese: return "中文"
        }
    }
}

/// Keys for every user-visible string.
public enum L10nKey: String, CaseIterable {
    case appName
    case keepAwake
    case previewSound
    case settings
    case quit
    case statusKeeping
    case statusIdleNotBluetooth
    case statusOff
    case outputLabel
    case bluetoothTag
    case noOutput
    case soundMode
    case modeUltraLow
    case modeSilent
    case strength
    case launchAtLogin
    case quietHours
    case language
    case softer
    case louder
    case loginItemError
}

/// Runtime string lookup for the active language, falling back to English then the raw key.
public struct L10n {
    public var language: AppLanguage
    public init(language: AppLanguage) { self.language = language }

    public func t(_ key: L10nKey) -> String {
        Self.table[language]?[key] ?? Self.table[.english]?[key] ?? key.rawValue
    }

    static let table: [AppLanguage: [L10nKey: String]] = [
        .english: [
            .appName: "BlueKeeper",
            .keepAwake: "Keep speaker awake",
            .previewSound: "Preview keep-alive sound",
            .settings: "Settings…",
            .quit: "Quit",
            .statusKeeping: "Keeping awake",
            .statusIdleNotBluetooth: "Idle (output is not Bluetooth)",
            .statusOff: "Off",
            .outputLabel: "Output",
            .bluetoothTag: "Bluetooth",
            .noOutput: "No output device",
            .soundMode: "Sound mode",
            .modeUltraLow: "Ultra-low (near-silent)",
            .modeSilent: "Pure silent",
            .strength: "Keep-alive strength",
            .launchAtLogin: "Launch at login",
            .quietHours: "Quiet hours",
            .language: "Language",
            .softer: "Softer",
            .louder: "Louder",
            .loginItemError: "Couldn't update login item",
        ],
        .chinese: [
            .appName: "BlueKeeper",
            .keepAwake: "保持音箱连接",
            .previewSound: "试听保活音",
            .settings: "设置…",
            .quit: "退出",
            .statusKeeping: "保活中",
            .statusIdleNotBluetooth: "待命(当前输出不是蓝牙)",
            .statusOff: "已关闭",
            .outputLabel: "输出",
            .bluetoothTag: "蓝牙",
            .noOutput: "无输出设备",
            .soundMode: "声音模式",
            .modeUltraLow: "极低(近静音)",
            .modeSilent: "纯静音",
            .strength: "保活强度",
            .launchAtLogin: "开机自动启动",
            .quietHours: "深夜静默时段",
            .language: "语言",
            .softer: "更轻",
            .louder: "更强",
            .loginItemError: "无法更新登录项",
        ],
    ]
}
