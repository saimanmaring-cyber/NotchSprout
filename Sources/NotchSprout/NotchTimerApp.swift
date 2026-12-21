import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var viewModel = TimerViewModel()
    private var windowController: NotchWindowController?
    private var forestController: StudyForestWindowController?
    private var statusItem: NSStatusItem?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let forest = StudyForestWindowController(viewModel: viewModel)
        self.forestController = forest

        viewModel.focusBlocker.onReturnToStudy = { [weak self] in
            self?.openForest()
        }

        let controller = NotchWindowController(viewModel: viewModel) { [weak self] in
            self?.openForest()
        }
        self.windowController = controller
        controller.show()

        setupEditMenu()
        setupStatusItem()
    }

    private func setupEditMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "Quit NotchSprout", action: #selector(quitApp), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu

        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editMenuItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = Self.makeMonochromeJarStatusIcon()
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Start / Pause", action: #selector(togglePlayPause), keyEquivalent: " "))
        menu.addItem(NSMenuItem(title: "Reset", action: #selector(resetTimer), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(title: "Snap Timer to Notch", action: #selector(snapToNotch), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Tasks & Study Forest", action: #selector(openForest), keyEquivalent: "f"))
        menu.addItem(NSMenuItem(title: "Show / Hide Notch Timer", action: #selector(toggleNotchVisibility), keyEquivalent: "n"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit NotchSprout", action: #selector(quitApp), keyEquivalent: "q"))

        menu.items.forEach { $0.target = self }
        item.menu = menu
        self.statusItem = item
    }

    @objc private func togglePlayPause() {
        viewModel.togglePlayPause()
    }

    @objc private func resetTimer() {
        viewModel.reset()
    }

    @objc private func snapToNotch() {
        windowController?.snapToNotch()
    }

    @objc private func openForest() {
        forestController?.show()
    }

    @objc private func toggleNotchVisibility() {
        guard let windowController else { return }
        if windowController.isVisible {
            windowController.hide()
        } else {
            windowController.show()
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    /// Crisp adaptive monochrome menu bar jar icon matching the exact wide apothecary jar silhouette
    private static func makeMonochromeJarStatusIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()

            // Wide pill-shaped cork cap
            let cork = NSBezierPath(roundedRect: NSRect(x: 6.2, y: 14.0, width: 5.6, height: 2.3), xRadius: 1.0, yRadius: 1.0)
            cork.fill()

            // Flat glass neck lip
            let lip = NSBezierPath(roundedRect: NSRect(x: 5.0, y: 12.6, width: 8.0, height: 1.2), xRadius: 0.6, yRadius: 0.6)
            lip.fill()

            // Wide chunky rounded-square jar outline
            let jar = NSBezierPath()
            jar.move(to: NSPoint(x: 6.0, y: 12.6))
            jar.line(to: NSPoint(x: 6.0, y: 11.4))
            jar.line(to: NSPoint(x: 4.4, y: 11.4))
            jar.curve(to: NSPoint(x: 2.6, y: 9.6), controlPoint1: NSPoint(x: 3.3, y: 11.4), controlPoint2: NSPoint(x: 2.6, y: 10.7))
            jar.line(to: NSPoint(x: 2.6, y: 4.0))
            jar.curve(to: NSPoint(x: 4.6, y: 2.0), controlPoint1: NSPoint(x: 2.6, y: 2.8), controlPoint2: NSPoint(x: 3.4, y: 2.0))
            jar.line(to: NSPoint(x: 13.4, y: 2.0))
            jar.curve(to: NSPoint(x: 15.4, y: 4.0), controlPoint1: NSPoint(x: 14.6, y: 2.0), controlPoint2: NSPoint(x: 15.4, y: 2.8))
            jar.line(to: NSPoint(x: 15.4, y: 9.6))
            jar.curve(to: NSPoint(x: 13.6, y: 11.4), controlPoint1: NSPoint(x: 15.4, y: 10.7), controlPoint2: NSPoint(x: 14.7, y: 11.4))
            jar.line(to: NSPoint(x: 12.0, y: 11.4))
            jar.line(to: NSPoint(x: 12.0, y: 12.6))
            jar.lineWidth = 1.45
            jar.lineCapStyle = .round
            jar.lineJoinStyle = .round
            jar.stroke()

            // Crisp horizontal water fill in lower ~45%
            let water = NSBezierPath(roundedRect: NSRect(x: 3.9, y: 3.1, width: 10.2, height: 3.8), xRadius: 1.0, yRadius: 1.0)
            NSColor.black.withAlphaComponent(0.76).setFill()
            water.fill()

            return true
        }
        img.isTemplate = true
        return img
    }
}
