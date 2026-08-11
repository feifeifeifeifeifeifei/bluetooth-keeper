import Foundation
import AVFoundation

/// Owns an `AVAudioEngine` that streams a continuous keep-alive buffer to the current
/// default output device. Rebuilds itself when the audio route changes.
public final class KeepAliveEngine {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!

    private var mode: KeepAliveMode = .ultraLow
    private var amplitudeDB: Double = -70
    private var buffer: AVAudioPCMBuffer?
    private var configObserver: NSObjectProtocol?

    public private(set) var isRunning = false

    public init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 1.0
        buffer = SignalGenerator.makeBuffer(mode: mode, amplitudeDB: amplitudeDB)
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            self?.handleConfigurationChange()
        }
    }

    deinit {
        if let configObserver { NotificationCenter.default.removeObserver(configObserver) }
    }

    /// Update the signal. Regenerates the buffer and, if running, reschedules it live.
    public func configure(mode: KeepAliveMode, amplitudeDB: Double) {
        self.mode = mode
        self.amplitudeDB = amplitudeDB
        buffer = SignalGenerator.makeBuffer(mode: mode, amplitudeDB: amplitudeDB)
        if isRunning { reschedule() }
    }

    public func setRunning(_ running: Bool) {
        running ? start() : stop()
    }

    /// Play ~2 seconds of the current signal at its real level so the user can hear how quiet it is.
    public func previewOnce() {
        guard !isRunning else { return } // when running, the same signal is already streaming
        let previewBuffer = SignalGenerator.makeBuffer(mode: mode, amplitudeDB: amplitudeDB)
        do {
            if !engine.isRunning { try engine.start() }
            player.scheduleBuffer(previewBuffer, at: nil, options: [], completionHandler: nil)
            player.scheduleBuffer(previewBuffer, at: nil, options: [], completionHandler: nil)
            player.play()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
                guard let self, !self.isRunning else { return }
                self.player.stop()
                self.engine.stop()
            }
        } catch {
            // No output device / engine unavailable — nothing to preview.
        }
    }

    // MARK: - Private

    private func start() {
        guard !isRunning else { return }
        if buffer == nil { buffer = SignalGenerator.makeBuffer(mode: mode, amplitudeDB: amplitudeDB) }
        do {
            try engine.start()
            reschedule()
            isRunning = true
        } catch {
            isRunning = false
        }
    }

    private func stop() {
        guard isRunning else { return }
        player.stop()
        engine.stop()
        isRunning = false
    }

    private func reschedule() {
        guard let buffer else { return }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        if engine.isRunning { player.play() }
    }

    private func handleConfigurationChange() {
        guard isRunning else { return }
        // The output route changed (e.g. switched devices). Rebuild the stream.
        player.stop()
        engine.stop()
        isRunning = false
        start()
    }
}
