import Foundation
import CoreAudio
import Combine

/// Watches the system default output device and publishes its name and whether it is Bluetooth.
public final class OutputDeviceMonitor: ObservableObject {
    @Published public private(set) var deviceName: String?
    @Published public private(set) var isBluetooth: Bool = false

    private let queue = DispatchQueue(label: "com.feiren.BlueKeeper.deviceMonitor")
    private var listenerBlock: AudioObjectPropertyListenerBlock?
    private var listening = false

    public init() {}

    private static var defaultOutputAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)

    /// Begin observing default-output changes. Also performs an immediate refresh.
    public func start() {
        guard !listening else { refresh(); return }
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            self?.refresh()
        }
        listenerBlock = block
        var address = Self.defaultOutputAddress
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, queue, block)
        listening = true
        refresh()
    }

    public func stop() {
        guard listening, let block = listenerBlock else { return }
        var address = Self.defaultOutputAddress
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, queue, block)
        listening = false
        listenerBlock = nil
    }

    /// Re-read the current default output device and republish on the main thread.
    public func refresh() {
        let id = Self.defaultOutputDeviceID()
        let name = id.flatMap { Self.name(of: $0) }
        let bt: Bool
        if let id, let transport = Self.transportType(of: id) {
            bt = DeviceClassification.isBluetooth(transportType: transport)
        } else {
            bt = false
        }
        let publish = { [weak self] in
            guard let self else { return }
            self.deviceName = name
            self.isBluetooth = bt
        }
        if Thread.isMainThread { publish() } else { DispatchQueue.main.async(execute: publish) }
    }

    // MARK: - CoreAudio reads

    static func defaultOutputDeviceID() -> AudioDeviceID? {
        var address = defaultOutputAddress
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        guard status == noErr, deviceID != 0 else { return nil }
        return deviceID
    }

    static func name(of device: AudioDeviceID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var cfName: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &cfName)
        guard status == noErr, let value = cfName?.takeRetainedValue() else { return nil }
        return value as String
    }

    static func transportType(of device: AudioDeviceID) -> UInt32? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var transport = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &transport)
        guard status == noErr else { return nil }
        return transport
    }
}
