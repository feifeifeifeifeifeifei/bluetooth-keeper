import Foundation
import ServiceManagement

/// Wraps `SMAppService.mainApp` for launch-at-login. When the app runs unbundled
/// (e.g. `swift run`), registration throws; callers should surface the error.
public enum LoginItemManager {
    public static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    public static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        }
    }
}
