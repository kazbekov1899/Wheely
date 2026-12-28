import AppKit

/// Приложения, в которых прокрутка остаётся такой, какой её сделала macOS.
struct Exclusions {
    var bundleIDs: Set<String> = []
    /// Поиск приложения по pid не бесплатный, а событий колеса много.
    private var cache: [pid_t: String?] = [:]

    init(bundleIDs: Set<String> = []) { self.bundleIDs = bundleIDs }

    /// Сбрасывается периодически, так как система переиспользует pid.
    mutating func clearCache() { cache.removeAll() }

    mutating func contains(_ event: CGEvent) -> Bool {
        guard !bundleIDs.isEmpty else { return false }
        // Прокрутка идёт в окно под курсором; его процесс macOS пишет в событие.
        var pid = pid_t(event.getIntegerValueField(.eventTargetUnixProcessID))
        if pid <= 0 { pid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0 }
        return contains(pid: pid)
    }

    mutating func contains(pid: pid_t) -> Bool {
        guard pid > 0 else { return false }
        if cache[pid] == nil {
            let app = NSRunningApplication(processIdentifier: pid)
            cache[pid] = .some(app.flatMap(Self.bundleID(of:)))
        }
        guard let id = cache[pid] ?? nil else { return false }
        return bundleIDs.contains(id)
    }

    /// Вспомогательные процессы внутри Foo.app считаются самим Foo.
    static func bundleID(of app: NSRunningApplication) -> String? {
        if let url = app.bundleURL, let outer = outermostApp(url),
           let id = Bundle(url: outer)?.bundleIdentifier { return id }
        return app.bundleIdentifier
    }

    static func outermostApp(_ url: URL) -> URL? {
        let parts = url.pathComponents
        guard let i = parts.firstIndex(where: { $0.lowercased().hasSuffix(".app") }) else { return nil }
        return URL(fileURLWithPath: NSString.path(withComponents: Array(parts[...i])))
    }
}
