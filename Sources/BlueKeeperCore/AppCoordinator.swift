import Foundation
import Combine
import AppKit

/// Wires settings + device monitor + quiet-hours schedule to the keep-alive engine,
/// and exposes the resolved state (and menu-bar icon) to the UI.
public final class AppCoordinator: ObservableObject {
    public let settings: SettingsStore
    public let monitor: OutputDeviceMonitor
    public let engine: KeepAliveEngine

    @Published public private(set) var isKeepingAlive = false
    @Published public private(set) var iconName = "speaker.slash"

    private var cancellables = Set<AnyCancellable>()
    private var tickTimer: Timer?
    /// Injectable clock for tests; returns the current minute-of-day.
    private let minuteOfDayProvider: () -> Int

    public init(defaults: UserDefaults = .standard,
                monitor: OutputDeviceMonitor = OutputDeviceMonitor(),
                engine: KeepAliveEngine = KeepAliveEngine(),
                minuteOfDayProvider: @escaping () -> Int = AppCoordinator.systemMinuteOfDay) {
        self.settings = SettingsStore(defaults: defaults)
        self.monitor = monitor
        self.engine = engine
        self.minuteOfDayProvider = minuteOfDayProvider

        engine.configure(mode: settings.mode, amplitudeDB: settings.amplitudeDB)

        // `@Published` emits in `willSet`, so defer to the next main-loop cycle
        // (`.receive(on:)`) to ensure `reevaluate()` reads committed values.
        settings.$mode.combineLatest(settings.$amplitudeDB)
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] mode, amp in
                self?.engine.configure(mode: mode, amplitudeDB: amp)
                self?.reevaluate()
            }
            .store(in: &cancellables)

        for publisher in [settings.$enabled, settings.$quietHoursEnabled] {
            publisher.dropFirst().receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.reevaluate() }.store(in: &cancellables)
        }
        settings.$quietStartMinute.dropFirst().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reevaluate() }.store(in: &cancellables)
        settings.$quietEndMinute.dropFirst().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reevaluate() }.store(in: &cancellables)
        monitor.$isBluetooth.dropFirst().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reevaluate() }.store(in: &cancellables)
    }

    /// Start observing the system: device changes, a periodic quiet-hours tick, and wake-from-sleep.
    public func startMonitoring() {
        monitor.start()
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in self?.reevaluate() }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.monitor.refresh()
            self?.reevaluate()
        }
        reevaluate()
    }

    /// Recompute whether the engine should run and update published state.
    public func reevaluate() {
        let inQuiet = settings.quietHoursEnabled &&
            QuietHours.contains(minuteOfDay: minuteOfDayProvider(),
                                start: settings.quietStartMinute,
                                end: settings.quietEndMinute)
        let run = EngineStateMachine.shouldRun(enabled: settings.enabled,
                                               outputIsBluetooth: monitor.isBluetooth,
                                               inQuietHours: inQuiet)
        engine.setRunning(run)
        if isKeepingAlive != run { isKeepingAlive = run }

        let newIcon = !settings.enabled ? "speaker.slash" : (run ? "speaker.wave.2.fill" : "speaker.wave.1")
        if iconName != newIcon { iconName = newIcon }
    }

    public static func systemMinuteOfDay() -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
