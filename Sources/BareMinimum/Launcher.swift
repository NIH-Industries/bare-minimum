import AppKit
import BareMinimumCore

/// Finds the items and does what they say.
enum Launcher {
    private static let home = FileManager.default.homeDirectoryForCurrentUser
    private static let lastUsedKey = "lastUsed"

    static func items() -> [Item] {
        let finder = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")
        return [.lock] + Booksmart.bookmarks(home: home) + Apps.scan(Apps.folders(home: home), extra: [finder])
    }

    static var lastUsed: [String: Double] {
        UserDefaults.standard.dictionary(forKey: lastUsedKey) as? [String: Double] ?? [:]
    }

    /// `failed` is called on the main thread with what went wrong, if anything does.
    static func run(_ item: Item, values: [String] = [], failed: @escaping (String) -> Void) {
        UserDefaults.standard.set(
            lastUsed.merging([item.id: Date().timeIntervalSince1970]) { $1 }, forKey: lastUsedKey)
        switch item.action {
        case .app(let url):
            NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, error in
                guard let error else { return }
                DispatchQueue.main.async { failed(error.localizedDescription) }
            }
        case .bookmark:
            openBookmark([item.name] + values, failed: failed)
        case .lock:
            if !lockScreen() { failed("macOS wouldn't lock the screen") }
        }
    }

    private static func openBookmark(_ arguments: [String], failed: @escaping (String) -> Void) {
        let folders = [
            home.path + "/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", home.path + "/.cargo/bin",
        ]
        guard let folder = folders.first(where: {
            FileManager.default.isExecutableFile(atPath: $0 + "/booksmart")
        }) else { return failed("booksmart isn't installed") }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: folder + "/booksmart")
        process.arguments = arguments
        // booksmart looks for its browser's CLI on the PATH
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["PATH": (folders + ["/usr/bin", "/bin", "/usr/sbin", "/sbin"]).joined(separator: ":")]) { $1 }
        let errors = Pipe()
        process.standardError = errors
        process.standardOutput = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        DispatchQueue.global(qos: .userInitiated).async {
            var message: String?
            do {
                try process.run()
                let output = errors.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                if process.terminationStatus != 0 {
                    message = String(decoding: output, as: UTF8.self)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                }
            } catch {
                message = error.localizedDescription
            }
            if let message { DispatchQueue.main.async { failed(message) } }
        }
    }

    /// What the Apple menu's Lock Screen does. There's no public call for it,
    /// and faking ⌃⌘Q would need the Accessibility permission.
    private static func lockScreen() -> Bool {
        guard let lock = lockFunction() else { return false }
        return lock() == 0
    }

    private static func lockFunction() -> (@convention(c) () -> Int32)? {
        let path = "/System/Library/PrivateFrameworks/login.framework/Versions/Current/login"
        guard let library = dlopen(path, RTLD_LAZY), let symbol = dlsym(library, "SACLockScreenImmediate")
        else { return nil }
        return unsafeBitCast(symbol, to: (@convention(c) () -> Int32).self)
    }
}
