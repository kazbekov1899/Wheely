import AppKit
import ServiceManagement
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let tap = ScrollTap()
    private let defaults = UserDefaults.standard
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var timer: Timer?

    private var enabled: Bool { defaults.bool(forKey: "enabled") }
    private var excluded: Set<String> {
        get { Set(defaults.stringArray(forKey: "excludedApps") ?? []) }
        set { defaults.set(newValue.sorted(), forKey: "excludedApps") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["enabled": true, "lines": 3, "acceleration": false])

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        // Системный запрос на «Универсальный доступ»; без него перехват не работает.
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)

        sync()
        // Замечаем выдачу и отзыв разрешения без перезапуска.
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.sync()
        }
    }

    /// Приводит перехват и значок в соответствие с настройками и разрешением.
    private func sync() {
        tap.engine.linesPerNotch = min(max(defaults.integer(forKey: "lines"), 1), 20)
        tap.engine.acceleration = defaults.bool(forKey: "acceleration")
        tap.exclusions.bundleIDs = excluded
        tap.exclusions.clearCache()
        if enabled && AXIsProcessTrusted() { tap.start() } else { tap.stop() }

        let image = NSImage(systemSymbolName: "computermouse", accessibilityDescription: "Wheely")
        if statusItem.button?.image == nil { statusItem.button?.image = image }
        statusItem.button?.appearsDisabled = !tap.isRunning
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        sync()
        menu.removeAllItems()

        if !AXIsProcessTrusted() {
            add(to: menu, "⚠️ Разрешить универсальный доступ…", #selector(openAccessibility))
            menu.addItem(.separator())
        } else if enabled && !tap.isRunning {
            menu.addItem(NSMenuItem(title: "⚠️ Не удалось включить перехват", action: nil, keyEquivalent: ""))
            menu.addItem(.separator())
        }
        add(to: menu, "Включено", #selector(toggleEnabled), on: enabled)

        let lines = NSMenu()
        for n in 1...10 {
            let title = n == 3 ? "3 (как в Windows)" : "\(n)"
            add(to: lines, title, #selector(setLines(_:)), on: n == tap.engine.linesPerNotch).tag = n
        }
        let linesItem = NSMenuItem(title: "Строк за щелчок: \(tap.engine.linesPerNotch)", action: nil, keyEquivalent: "")
        linesItem.submenu = lines
        menu.addItem(linesItem)

        add(to: menu, "Ускорять быструю прокрутку", #selector(toggleAcceleration), on: tap.engine.acceleration)

        let excludedItem = NSMenuItem(
            title: excluded.isEmpty ? "Исключения" : "Исключения: \(excluded.count)", action: nil, keyEquivalent: "")
        excludedItem.submenu = exclusionsMenu()
        menu.addItem(excludedItem)
        menu.addItem(.separator())
        add(to: menu, "Запускать при входе", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Выйти", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    /// Открытые приложения и все уже исключённые; галочка — прокрутка не меняется.
    private func exclusionsMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Не менять прокрутку в:", action: nil, keyEquivalent: ""))

        var urls: [String: URL?] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            if let id = Exclusions.bundleID(of: app) {
                urls[id] = .some(app.bundleURL.flatMap(Exclusions.outermostApp))
            }
        }
        for id in excluded where urls[id] == nil {
            urls[id] = .some(NSWorkspace.shared.urlForApplication(withBundleIdentifier: id))
        }

        let apps = urls.map { id, url in
            (id: id, url: url, name: url.map { FileManager.default.displayName(atPath: $0.path) } ?? id)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        for app in apps {
            let item = add(to: menu, app.name, #selector(toggleExcluded(_:)), on: excluded.contains(app.id))
            item.representedObject = app.id
            if let url = app.url {
                let icon = NSWorkspace.shared.icon(forFile: url.path)
                icon.size = NSSize(width: 16, height: 16)
                item.image = icon
            }
        }
        menu.addItem(.separator())
        add(to: menu, "Выбрать приложение…", #selector(chooseExcluded))
        return menu
    }

    @discardableResult
    private func add(to menu: NSMenu, _ title: String, _ action: Selector, on: Bool = false) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        menu.addItem(item)
        return item
    }

    @objc private func openAccessibility() {
        NSWorkspace.shared.open(URL(string:
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func toggleEnabled() {
        defaults.set(!enabled, forKey: "enabled")
        sync()
    }

    @objc private func setLines(_ sender: NSMenuItem) {
        defaults.set(sender.tag, forKey: "lines")
        sync()
    }

    @objc private func toggleAcceleration() {
        defaults.set(!tap.engine.acceleration, forKey: "acceleration")
        sync()
    }

    @objc private func toggleExcluded(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        excluded.formSymmetricDifference([id])
        sync()
    }

    @objc private func chooseExcluded() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.prompt = "Исключить"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK else { return }
        excluded.formUnion(panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier })
        sync()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
                if SMAppService.mainApp.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
