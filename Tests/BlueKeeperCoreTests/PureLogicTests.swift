import XCTest
import CoreAudio
import AVFoundation
@testable import BlueKeeperCore

final class ScaffoldTests: XCTestCase {
    func testVersion() {
        XCTAssertEqual(BlueKeeper.version, "1.0.1")
        XCTAssertEqual(BlueKeeper.bundleIdentifier, "com.feiren.BlueKeeper")
    }
}

final class QuietHoursTests: XCTestCase {
    func testDaytimeWindow() {
        XCTAssertTrue(QuietHours.contains(minuteOfDay: 9 * 60, start: 8 * 60, end: 17 * 60))
        XCTAssertFalse(QuietHours.contains(minuteOfDay: 7 * 60, start: 8 * 60, end: 17 * 60))
    }
    func testWrapsMidnight() {
        XCTAssertTrue(QuietHours.contains(minuteOfDay: 0, start: 23 * 60, end: 8 * 60))
        XCTAssertTrue(QuietHours.contains(minuteOfDay: 23 * 60 + 30, start: 23 * 60, end: 8 * 60))
        XCTAssertFalse(QuietHours.contains(minuteOfDay: 12 * 60, start: 23 * 60, end: 8 * 60))
    }
    func testBoundariesHalfOpen() {
        XCTAssertTrue(QuietHours.contains(minuteOfDay: 8 * 60, start: 8 * 60, end: 17 * 60))
        XCTAssertFalse(QuietHours.contains(minuteOfDay: 17 * 60, start: 8 * 60, end: 17 * 60))
    }
    func testEmptyWindow() {
        XCTAssertFalse(QuietHours.contains(minuteOfDay: 100, start: 60, end: 60))
    }
}

final class DeviceClassificationTests: XCTestCase {
    func testBluetoothTransports() {
        XCTAssertTrue(DeviceClassification.isBluetooth(transportType: kAudioDeviceTransportTypeBluetooth))
        XCTAssertTrue(DeviceClassification.isBluetooth(transportType: kAudioDeviceTransportTypeBluetoothLE))
    }
    func testNonBluetoothTransports() {
        XCTAssertFalse(DeviceClassification.isBluetooth(transportType: kAudioDeviceTransportTypeBuiltIn))
        XCTAssertFalse(DeviceClassification.isBluetooth(transportType: kAudioDeviceTransportTypeUSB))
        XCTAssertFalse(DeviceClassification.isBluetooth(transportType: kAudioDeviceTransportTypeHDMI))
    }
}

final class EngineStateMachineTests: XCTestCase {
    func testTruthTable() {
        func run(_ e: Bool, _ bt: Bool, _ q: Bool) -> Bool {
            EngineStateMachine.shouldRun(enabled: e, outputIsBluetooth: bt, inQuietHours: q)
        }
        XCTAssertTrue(run(true, true, false))
        XCTAssertFalse(run(false, true, false))
        XCTAssertFalse(run(true, false, false))
        XCTAssertFalse(run(true, true, true))
        XCTAssertFalse(run(false, false, true))
    }
}

final class SignalGeneratorTests: XCTestCase {
    func testSilentIsAllZeros() {
        let b = SignalGenerator.makeBuffer(mode: .silent, amplitudeDB: -70, sampleRate: 48000, frequency: 20)
        let p = b.floatChannelData![0]
        for i in 0..<Int(b.frameLength) { XCTAssertEqual(p[i], 0) }
    }
    func testUltraLowPeakMatchesAmplitude() {
        let db = -60.0
        let b = SignalGenerator.makeBuffer(mode: .ultraLow, amplitudeDB: db, sampleRate: 48000, frequency: 20)
        let p = b.floatChannelData![0]
        var peak: Float = 0
        for i in 0..<Int(b.frameLength) { peak = max(peak, abs(p[i])) }
        let expected = Float(pow(10.0, db / 20.0))
        XCTAssertEqual(peak, expected, accuracy: expected * 0.05)
    }
    func testBufferIsIntegerCycles() {
        let sr = 48000.0, f = 20.0
        let b = SignalGenerator.makeBuffer(mode: .ultraLow, amplitudeDB: -70, sampleRate: sr, frequency: f)
        let cycles = Double(b.frameLength) * f / sr
        XCTAssertEqual(cycles, cycles.rounded(), accuracy: 1e-9)
    }

    // MARK: WAV data (consumed by AVAudioPlayer)

    func testWAVHasRiffWaveHeader() {
        let d = SignalGenerator.makeWAVData(mode: .ultraLow, amplitudeDB: -60)
        XCTAssertGreaterThan(d.count, 44)
        XCTAssertEqual(String(bytes: d[0..<4], encoding: .ascii), "RIFF")
        XCTAssertEqual(String(bytes: d[8..<12], encoding: .ascii), "WAVE")
    }

    func testWAVIsPlayableByAVAudioPlayer() throws {
        let d = SignalGenerator.makeWAVData(mode: .ultraLow, amplitudeDB: -60)
        // Constructing an AVAudioPlayer proves the bytes are a valid audio file.
        let player = try AVAudioPlayer(data: d)
        XCTAssertGreaterThan(player.duration, 0)
    }

    func testWAVSilentIsAllZeroSamples() {
        let d = SignalGenerator.makeWAVData(mode: .silent, amplitudeDB: -70)
        let samples = d.suffix(from: 44)                 // after the 44-byte header
        XCTAssertFalse(samples.isEmpty)
        XCTAssertTrue(samples.allSatisfy { $0 == 0 })
    }

    func testWAVUltraLowHasNonZeroSamples() {
        let d = SignalGenerator.makeWAVData(mode: .ultraLow, amplitudeDB: -40)
        let samples = d.suffix(from: 44)
        XCTAssertTrue(samples.contains { $0 != 0 })
    }
}

final class L10nTests: XCTestCase {
    func testDefaultsEnglish() {
        XCTAssertEqual(L10n(language: .english).t(.keepAwake), "Keep speaker awake")
    }
    func testChinese() {
        XCTAssertEqual(L10n(language: .chinese).t(.keepAwake), "保持音箱连接")
    }
    func testEveryKeyResolvedInEveryLanguage() {
        for lang in AppLanguage.allCases {
            let l = L10n(language: lang)
            for key in L10nKey.allCases {
                XCTAssertFalse(l.t(key).isEmpty, "\(lang) missing \(key)")
            }
        }
    }
}
