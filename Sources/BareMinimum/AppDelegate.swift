import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let panel = LauncherPanel()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let loginItem = NSMenuItem(
        title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: "")
    private var hotKey: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = editMenu()
        addStatusItem()
        registerHotKey()
    }

    /// Opening the app again, say from Finder, shows the launcher too.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        panel.show()
        return false
    }

    /// ⌘Space. Carbon's hot keys are still the only ones that need no permission.
    private func registerHotKey() {
        var pressed = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, context in
                Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue().panel.toggle()
                return noErr
            }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), nil)
        let status = RegisterEventHotKey(
            UInt32(kVK_Space), UInt32(cmdKey), EventHotKeyID(signature: 0x4241_5245, id: 1),
            GetApplicationEventTarget(), 0, &hotKey)
        if status != noErr {
            panel.show(message: "Something else has ⌘Space (error \(status))")
        }
    }

    // MARK: Menu bar

    private func addStatusItem() {
        statusItem.button?.image = NSImage(
            systemSymbolName: "character.cursor.ibeam", accessibilityDescription: "Bare Minimum")
        let menu = NSMenu()
        menu.delegate = self
        let open = menu.addItem(withTitle: "Open", action: #selector(open), keyEquivalent: " ")
        open.target = self
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Bare Minimum", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func open() {
        panel.show()
    }

    @objc private func toggleStartAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            panel.show(message: error.localizedDescription)
        }
    }

    // MARK: Editing

    /// Never seen, but ⌘V and friends only work in a text field if a menu has them.
    private func editMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let menu = NSMenu()
        for submenu in [NSMenu(), edit] {
            let item = NSMenuItem()
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }
}
