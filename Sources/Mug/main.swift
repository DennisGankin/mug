import AppKit
import IOKit.pwr_mgt
import ServiceManagement

/// Holds the same power assertion as `caffeinate -d`: the display (and so the Mac) won't idle-sleep.
final class Caffeine {
    private var assertion: IOPMAssertionID = 0
    private(set) var isActive = false

    func set(_ active: Bool) {
        guard active != isActive else { return }
        if active {
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Mug is keeping the display awake" as CFString,
                &assertion)
            isActive = result == kIOReturnSuccess
        } else {
            IOPMAssertionRelease(assertion)
            assertion = 0
            isActive = false
        }
    }
}

enum Icon {
    static let offAlpha: CGFloat = 0.55

    /// A filled cup in both states; the button dims it when off. Template images follow the menu bar's colour.
    static func image(active: Bool) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        let image = NSImage(systemSymbolName: "cup.and.saucer.fill",
                            accessibilityDescription: active ? "Keeping awake" : "Sleep allowed")?
            .withSymbolConfiguration(configuration)
        image?.isTemplate = true
        return image
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let caffeine = Caffeine()
    private var statusItem: NSStatusItem!
    private let startActive: Bool

    init(startActive: Bool) {
        self.startActive = startActive
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        caffeine.set(startActive)
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        caffeine.set(false)
    }

    private func refresh() {
        guard let button = statusItem.button else { return }
        button.image = Icon.image(active: caffeine.isActive)
        button.alphaValue = caffeine.isActive ? 1 : Icon.offAlpha
    }

    /// Left click toggles; right click (or control-click) opens the menu.
    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            caffeine.set(!caffeine.isActive)
            refresh()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let login = NSMenuItem(title: "Launch at login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Mug", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        // Attach the menu only for this click, so left click keeps toggling.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Mug: could not change launch at login: \(error.localizedDescription)")
        }
    }
}

// MARK: Entry point

let arguments = CommandLine.arguments

if let index = arguments.firstIndex(of: "--render"), arguments.count > index + 1 {
    // Write a preview PNG of the off and on icons on a dark menu-bar-like background.
    let scale: CGFloat = 4
    let size = NSSize(width: 70, height: 26)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(white: 0.11, alpha: 1).setFill()
    NSRect(origin: .zero, size: size).fill()
    for (slot, active) in [false, true].enumerated() {
        guard let symbol = Icon.image(active: active) else { continue }
        let tinted = NSImage(size: symbol.size, flipped: false) { rect in
            symbol.draw(in: rect)
            NSColor.white.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        let origin = NSPoint(x: 10 + CGFloat(slot) * 30, y: (size.height - symbol.size.height) / 2)
        tinted.draw(at: origin, from: .zero, operation: .sourceOver, fraction: active ? 1 : Icon.offAlpha)
    }
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arguments[index + 1]))
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate(startActive: arguments.contains("--on"))
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
