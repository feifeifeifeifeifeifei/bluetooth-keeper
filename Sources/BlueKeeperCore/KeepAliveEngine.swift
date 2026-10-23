import Foundation
import AVFoundation

/// Keeps a continuous, effectively inaudible signal flowing to the current default output.
///
/// Backed by `AVAudioPlayer` (not `AVAudioPlayerNode`): its `play()` returns a `Bool` and
/// it reports failures through `NSError`, so—unlike the engine/player-node graph it replaced—
/// it never raises an Objective-C exception that would abort the app when the audio route
/// changes (output device switch, Bluetooth reconnect, sleep/wake).
///
/// `setRunning(true)` is **self-healing**: it (re)starts the loop whenever the player isn't
/// actually playing, so a periodic re-evaluation (the coordinator's wake notification and
/// 30-second tick) revives playback if sleep/wake or a route change silently stopped it,
/// while a healthy loop is left untouched (no gaps in steady state).
public final class KeepAliveEngine {
    private var player: AVAudioPlayer?          // the keep-alive loop
    private var previewPlayer: AVAudioPlayer?   // one-shot preview, kept separate
    private var mode: KeepAliveMode = .ultraLow
    private var amplitudeDB: Double = -70

    public private(set) var isRunning = false

    public init() {}

    /// Update the signal. If currently running, rebuilds the looping player with the new signal.
    public func configure(mode: KeepAliveMode, amplitudeDB: Double) {
        self.mode = mode
        self.amplitudeDB = amplitudeDB
        if isRunning {
            isRunning = startLooping()
        }
    }

    public func setRunning(_ running: Bool) {
        if running {
            // Already genuinely playing? Leave it alone (no gap). Otherwise (re)start.
            if let p = player, p.isPlaying {
                isRunning = true
                return
            }
            isRunning = startLooping()
        } else {
            player?.stop()
            player = nil
            isRunning = false
        }
    }

    /// Play ~2 seconds of the current signal once, at its real level, so the user can hear
    /// how quiet it is while tuning. No-op while the keep-alive loop is already running.
    public func previewOnce() {
        guard !isRunning else { return }
        guard let p = makePlayer(loop: false) else { return }
        p.play()
        previewPlayer = p // retain until it finishes or is replaced
    }

    // MARK: - Private

    @discardableResult
    private func startLooping() -> Bool {
        guard let p = makePlayer(loop: true) else { return false }
        guard p.play() else { return false }
        player = p
        return true
    }

    private func makePlayer(loop: Bool) -> AVAudioPlayer? {
        let data = SignalGenerator.makeWAVData(mode: mode, amplitudeDB: amplitudeDB)
        guard let p = try? AVAudioPlayer(data: data) else { return nil }
        p.numberOfLoops = loop ? -1 : 0
        p.volume = 1.0
        p.prepareToPlay()
        return p
    }
}
