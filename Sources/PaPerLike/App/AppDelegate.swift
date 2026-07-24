import AppKit
import Combine
import CoreText
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: NSPanel!
    private let model = WallpaperStore()
    private var languageCancellable: AnyCancellable?

    override init() {
        super.init()
        log("delegate init")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        log("did finish launching")
        registerBundledFonts()
        installMainMenu()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = StatusIcon.make()
            button.image?.isTemplate = false
            button.toolTip = model.strings.openPaPer
            button.action = #selector(togglePopover(_:))
            button.target = self
            log("status item installed")
        } else {
            log("status item button missing")
        }

        createPanel()
        languageCancellable = model.$language.dropFirst().sink { [weak self] _ in
            Task { @MainActor in
                self?.updateAppChromeLocalization()
            }
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if panel.isVisible && panel.isKeyWindow {
            panel.orderOut(sender)
        } else {
            showWindow()
        }
    }

    private func showWindow() {
        if panel == nil {
            createPanel()
        }
        positionPanel()
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        log("show panel visible=\(panel.isVisible) key=\(panel.isKeyWindow) frame=\(panel.frame)")
    }

    private func createPanel() {
        panel = FloatingPanel(
            contentRect: NSRect(origin: .zero, size: AppMetrics.panelSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.contentViewController = NSHostingController(rootView: RootView(store: model))
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .moveToActiveSpace, .transient]
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        positionPanel()
        log("panel created")
    }

    private func positionPanel() {
        if let button = statusItem.button,
           let window = button.window {
            let buttonFrame = button.convert(button.bounds, to: nil)
            let screenFrame = window.convertToScreen(buttonFrame)
            let screen = window.screen ?? NSScreen.main
            let visibleFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            var x = screenFrame.midX - AppMetrics.panelSize.width / 2
            x = max(visibleFrame.minX + 8, min(x, visibleFrame.maxX - AppMetrics.panelSize.width - 8))
            let preferredY = screenFrame.minY - AppMetrics.panelSize.height - 6
            let fallbackY = visibleFrame.maxY - AppMetrics.panelSize.height - 18
            let y = max(visibleFrame.minY + 8, min(preferredY.isFinite ? preferredY : fallbackY, visibleFrame.maxY - AppMetrics.panelSize.height - 8))
            panel.setFrame(NSRect(x: x, y: y, width: AppMetrics.panelSize.width, height: AppMetrics.panelSize.height), display: true)
            return
        }

        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let frame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let x = frame.midX - AppMetrics.panelSize.width / 2
        let y = frame.maxY - AppMetrics.panelSize.height - 18
        panel.setFrame(NSRect(x: x, y: y, width: AppMetrics.panelSize.width, height: AppMetrics.panelSize.height), display: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()

        appMenu.addItem(NSMenuItem(title: model.strings.showPaPer, action: #selector(showFromMenu(_:)), keyEquivalent: "0"))
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: model.strings.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)
        NSApp.mainMenu = mainMenu
    }

    private func updateAppChromeLocalization() {
        statusItem.button?.toolTip = model.strings.openPaPer
        installMainMenu()
    }

    @objc private func showFromMenu(_ sender: AnyObject?) {
        showWindow()
    }

    private func registerBundledFonts() {
        guard let url = Bundle.main.url(forResource: "Lexend-Regular", withExtension: "ttf", subdirectory: "Fonts") else {
            log("Lexend font missing")
            return
        }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        log("Lexend font registered")
    }

    private func log(_ message: String) {
        let line = "[\(Date())] \(message)\n"
        let url = URL(fileURLWithPath: "/tmp/pa-per.log")
        guard let data = line.data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: url.path),
           let handle = try? FileHandle(forWritingTo: url) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }
}
