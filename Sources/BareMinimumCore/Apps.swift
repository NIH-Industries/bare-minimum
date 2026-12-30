import Foundation

public enum Apps {
    public static func folders(home: URL) -> [URL] {
        [
            URL(fileURLWithPath: "/Applications"),
            home.appendingPathComponent("Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: "/System/Library/CoreServices/Applications"),
            // Safari lives here; its link in /Applications is hidden, so the scan skips it.
            URL(fileURLWithPath: "/System/Cryptexes/App/System/Applications"),
        ]
    }

    /// The apps in `folders` and in folders directly inside them. Symlinks to
    /// apps count, under the symlink's name; an app reachable twice is listed once.
    public static func scan(_ folders: [URL], extra: [URL] = []) -> [Item] {
        var seen = Set<String>()
        var items: [Item] = []
        func add(_ url: URL) {
            guard seen.insert(url.resolvingSymlinksInPath().path).inserted else { return }
            items.append(Item(name: url.deletingPathExtension().lastPathComponent, action: .app(url)))
        }
        for folder in folders {
            for url in contents(folder) {
                if url.pathExtension == "app" {
                    add(url)
                } else if url.hasDirectoryPath {
                    contents(url).filter { $0.pathExtension == "app" }.forEach(add)
                }
            }
        }
        extra.forEach(add)
        return items
    }

    private static func contents(_ folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []
    }
}
