import AVFoundation

/// The two keep-alive sound modes.
public enum KeepAliveMode: String, Codable, CaseIterable {
    /// A continuous, effectively inaudible low-frequency sine carrying real signal energy.
    case ultraLow
    /// A continuous stream of digital silence (zero samples).
    case silent
}

/// Builds the keep-alive audio that is streamed to the output device.
public enum SignalGenerator {
    /// Number of frames nearest `durationSeconds` that holds an integer number of
    /// `frequency` cycles, so the audio loops without a click.
    static func loopFrameCount(sampleRate: Double, frequency: Double, durationSeconds: Double) -> Int {
        let samplesPerCycle = sampleRate / frequency
        let cycles = max(1.0, ((sampleRate * durationSeconds) / samplesPerCycle).rounded())
        return Int((cycles * samplesPerCycle).rounded())
    }

    /// Raw float samples for the given mode: zeros for `.silent`, a `frequency` Hz sine at
    /// peak amplitude `10^(amplitudeDB / 20)` for `.ultraLow`.
    static func renderSamples(mode: KeepAliveMode, amplitudeDB: Double,
                              sampleRate: Double, frequency: Double, count: Int) -> [Float] {
        var out = [Float](repeating: 0, count: count)
        guard mode == .ultraLow else { return out }
        let amp = Float(pow(10.0, amplitudeDB / 20.0))
        let w = 2.0 * Double.pi * frequency / sampleRate
        for i in 0..<count { out[i] = amp * Float(sin(w * Double(i))) }
        return out
    }

    /// A mono float32 PCM buffer holding ~1 second of the signal (integer cycles).
    public static func makeBuffer(mode: KeepAliveMode,
                                  amplitudeDB: Double,
                                  sampleRate: Double = 48_000,
                                  frequency: Double = 20) -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frames = loopFrameCount(sampleRate: sampleRate, frequency: frequency, durationSeconds: 1)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        let samples = renderSamples(mode: mode, amplitudeDB: amplitudeDB,
                                    sampleRate: sampleRate, frequency: frequency, count: frames)
        let ptr = buffer.floatChannelData![0]
        for i in 0..<frames { ptr[i] = samples[i] }
        return buffer
    }

    /// An in-memory 16-bit PCM mono WAV file of the signal, looping-ready (integer cycles).
    ///
    /// `AVAudioPlayer` consumes this directly; it uses NSError/Bool rather than the
    /// exception-raising `AVAudioPlayerNode`, so it cannot abort the app.
    public static func makeWAVData(mode: KeepAliveMode,
                                   amplitudeDB: Double,
                                   sampleRate: Double = 48_000,
                                   frequency: Double = 20,
                                   durationSeconds: Double = 2) -> Data {
        let frameCount = loopFrameCount(sampleRate: sampleRate, frequency: frequency,
                                        durationSeconds: durationSeconds)
        let floats = renderSamples(mode: mode, amplitudeDB: amplitudeDB,
                                   sampleRate: sampleRate, frequency: frequency, count: frameCount)
        var pcm = [Int16](repeating: 0, count: frameCount)
        for i in 0..<frameCount {
            let clamped = max(-1.0, min(1.0, floats[i]))
            pcm[i] = Int16((clamped * 32767.0).rounded())
        }

        let channels: UInt16 = 1
        let bits: UInt16 = 16
        let byteRate = UInt32(sampleRate) * UInt32(channels) * UInt32(bits / 8)
        let blockAlign = channels * (bits / 8)
        let dataSize = UInt32(frameCount * Int(bits / 8))

        var d = Data()
        func put<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { d.append(contentsOf: $0) }
        }
        d.append(contentsOf: Array("RIFF".utf8))
        put(UInt32(36) + dataSize)
        d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8))
        put(UInt32(16))      // PCM fmt chunk size
        put(UInt16(1))       // PCM
        put(channels)
        put(UInt32(sampleRate))
        put(byteRate)
        put(blockAlign)
        put(bits)
        d.append(contentsOf: Array("data".utf8))
        put(dataSize)
        pcm.withUnsafeBufferPointer { for s in $0 { put(s) } }
        return d
    }
}
