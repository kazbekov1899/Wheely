import ApplicationServices

/// Системный перехват событий колеса. Работает на главном потоке.
final class ScrollTap {
    var engine = ScrollEngine()
    var exclusions = Exclusions()
    private var port: CFMachPort?
    private var source: CFRunLoopSource?

    var isRunning: Bool { port.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    @discardableResult
    func start() -> Bool {
        if isRunning { return true }
        stop()
        let callback: CGEventTapCallBack = { _, type, event, info in
            let tap = Unmanaged<ScrollTap>.fromOpaque(info!).takeUnretainedValue()
            switch type {
            case .scrollWheel:
                if !tap.exclusions.contains(event) {
                    tap.engine.process(event, now: ProcessInfo.processInfo.systemUptime)
                }
            case .tapDisabledByTimeout:
                if let port = tap.port { CGEvent.tapEnable(tap: port, enable: true) }
            default:
                break // Остальные отключения восстановит таймер приложения.
            }
            return Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(1) << CGEventType.scrollWheel.rawValue,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        self.port = port
        source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let port {
            CGEvent.tapEnable(tap: port, enable: false)
            CFMachPortInvalidate(port)
        }
        source = nil
        port = nil
    }
}
