import AppKit
import BareMinimumCore

// Apps inherit the environment of whatever launched them. If this was started
// from a terminal, don't hand that terminal's variables to every app it opens.
let keep: Set = ["HOME", "USER", "LOGNAME", "SHELL", "TMPDIR", "LANG", "SSH_AUTH_SOCK", "XPC_FLAGS", "XPC_SERVICE_NAME"]
for name in ProcessInfo.processInfo.environment.keys where !keep.contains(name) && !name.hasPrefix("__CF") {
    unsetenv(name)
}
setenv("PATH", "/usr/bin:/bin:/usr/sbin:/sbin", 1)

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case "--list":
    // what a query finds, without the window
    let query = arguments.dropFirst().joined(separator: " ")
    for item in search(query, in: Launcher.items(), lastUsed: Launcher.lastUsed) { print(item.id) }
default:
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
