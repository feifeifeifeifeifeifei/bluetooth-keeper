import XCTest
@testable import BlueKeeperCore

final class SettingsStoreTests: XCTestCase {
    private func suite() -> UserDefaults {
        UserDefaults(suiteName: "test.\(UUID().uuidString)")!
    }

    func testDefaults() {
        let s = SettingsStore(defaults: suite())
        XCTAssertFalse(s.enabled)
        XCTAssertEqual(s.mode, .ultraLow)
        XCTAssertEqual(s.amplitudeDB, -70)
        XCTAssertEqual(s.language, .english)
        XCTAssertFalse(s.quietHoursEnabled)
        XCTAssertEqual(s.quietStartMinute, 0)
        XCTAssertEqual(s.quietEndMinute, 480)
    }

    func testPersistence() {
        let d = suite()
        do {
            let s = SettingsStore(defaults: d)
            s.mode = .silent
            s.amplitudeDB = -55
            s.language = .chinese
        }
        let s2 = SettingsStore(defaults: d)
        XCTAssertEqual(s2.mode, .silent)
        XCTAssertEqual(s2.amplitudeDB, -55)
        XCTAssertEqual(s2.language, .chinese)
    }

    func testAmplitudeClamped() {
        let s = SettingsStore(defaults: suite())
        s.amplitudeDB = -999
        XCTAssertEqual(s.amplitudeDB, -80)
        s.amplitudeDB = 0
        XCTAssertEqual(s.amplitudeDB, -50)
    }
}

final class OutputDeviceMonitorSmokeTests: XCTestCase {
    func testRefreshDoesNotCrash() {
        let m = OutputDeviceMonitor()
        m.refresh()
        // isBluetooth is a non-optional Bool established by refresh(); just assert it read a value.
        XCTAssertTrue(m.isBluetooth == true || m.isBluetooth == false)
    }

    func testStartStopDoesNotCrash() {
        let m = OutputDeviceMonitor()
        m.start()
        m.stop()
    }
}

final class LoginItemManagerSmokeTests: XCTestCase {
    func testIsEnabledReadable() {
        // Unbundled test runner: value may be false or throw internally, but reading must not crash.
        _ = LoginItemManager.isEnabled
    }
}

final class KeepAliveEngineSmokeTests: XCTestCase {
    func testConfigureAndToggleDoesNotCrash() {
        let e = KeepAliveEngine()
        e.configure(mode: .ultraLow, amplitudeDB: -70)
        e.setRunning(true)
        e.setRunning(false)
        e.configure(mode: .silent, amplitudeDB: -70)
        XCTAssertFalse(e.isRunning)
    }

    /// Reproduces the shape of the crash path: reconfiguring and re-toggling while running.
    /// Previously this routed through AVAudioPlayerNode.play() and could raise an
    /// uncatchable Objective-C exception; it must now be safe.
    func testReconfigureWhileRunningDoesNotCrash() {
        let e = KeepAliveEngine()
        e.setRunning(true)
        e.configure(mode: .silent, amplitudeDB: -70)   // rebuild while running
        e.configure(mode: .ultraLow, amplitudeDB: -55) // rebuild again
        for _ in 0..<5 { e.setRunning(true); e.setRunning(false) }
        e.previewOnce()
        e.setRunning(false)
        XCTAssertFalse(e.isRunning)
    }

    func testIdempotentStartStop() {
        let e = KeepAliveEngine()
        e.setRunning(false)                 // stop when already stopped
        e.setRunning(true)
        e.setRunning(true)                  // start when already started
        e.setRunning(false)
        XCTAssertFalse(e.isRunning)
    }
}

final class AppCoordinatorTests: XCTestCase {
    private func suite() -> UserDefaults {
        UserDefaults(suiteName: "test.\(UUID().uuidString)")!
    }

    func testIconReflectsEnabledWithoutBluetooth() {
        let c = AppCoordinator(defaults: suite(), minuteOfDayProvider: { 12 * 60 })
        XCTAssertEqual(c.iconName, "speaker.slash")   // disabled by default
        c.settings.enabled = true
        c.reevaluate()                                 // read committed value directly
        // enabled but the (unstarted) monitor reports no Bluetooth output → waiting.
        XCTAssertEqual(c.iconName, "speaker.wave.1")
        XCTAssertFalse(c.isKeepingAlive)
    }

    func testQuietHoursGatesRun() {
        let c = AppCoordinator(defaults: suite(), minuteOfDayProvider: { 1 * 60 }) // 01:00
        c.settings.enabled = true
        c.settings.quietHoursEnabled = true
        c.settings.quietStartMinute = 0      // 00:00
        c.settings.quietEndMinute = 8 * 60   // 08:00
        c.reevaluate()
        XCTAssertFalse(c.isKeepingAlive)     // inside quiet hours → never runs
    }
}
