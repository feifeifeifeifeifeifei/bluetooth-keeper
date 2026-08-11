import AVFoundation

/// The two keep-alive sound modes.
public enum KeepAliveMode: String, Codable, CaseIterable {
    /// A continuous, effectively inaudible low-frequency sine carrying real signal energy.
    case ultraLow
    /// A continuous stream of digital silence (zero samples).
    case silent
}

/// Builds the looping PCM buffer that is streamed to the output device.
public enum SignalGenerator {
    /// Creates a mono float32 buffer holding an integer number of `frequency` cycles (~1 second),
    /// so it loops without a click.
    ///
    /// - `.silent`  → all zeros.
    /// - `.ultraLow` → a `frequency` Hz sine whose peak amplitude is `10^(amplitudeDB / 20)`.
    public static func makeBuffer(mode: KeepAliveMode,
                                  amplitudeDB: Double,
                                  sampleRate: Double = 48_000,
                                  frequency: Double = 20) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let samplesPerCycle = sampleRate / frequency
        // Integer number of cycles nearest ~1 second → seamless loop.
        let cycles = max(1.0, (sampleRate / samplesPerCycle).rounded())
        let frames = AVAudioFrameCount((cycles * samplesPerCycle).rounded())

        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let ptr = buffer.floatChannelData![0]

        switch mode {
        case .silent:
            for i in 0..<Int(frames) { ptr[i] = 0 }
        case .ultraLow:
            let amp = Float(pow(10.0, amplitudeDB / 20.0))
            let w = 2.0 * Double.pi * frequency / sampleRate
            for i in 0..<Int(frames) { ptr[i] = amp * Float(sin(w * Double(i))) }
        }
        return buffer
    }
}
