/// The single source of truth for whether the keep-alive engine should be running.
public enum EngineStateMachine {
    public static func shouldRun(enabled: Bool, outputIsBluetooth: Bool, inQuietHours: Bool) -> Bool {
        enabled && outputIsBluetooth && !inQuietHours
    }
}
