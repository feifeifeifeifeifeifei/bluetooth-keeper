import CoreAudio

/// Classifies a CoreAudio device by its transport type.
public enum DeviceClassification {
    /// Whether a device with the given `kAudioDevicePropertyTransportType` is Bluetooth.
    public static func isBluetooth(transportType: UInt32) -> Bool {
        transportType == kAudioDeviceTransportTypeBluetooth
            || transportType == kAudioDeviceTransportTypeBluetoothLE
    }
}
