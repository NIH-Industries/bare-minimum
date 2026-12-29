import Foundation

/// Lists booksmart's bookmarks. Opening one is left to booksmart itself, so
/// this reads only what a list needs: names, and which want values typed in.
public enum Booksmart {
    public static func bookmarks(home: URL) -> [Item] {
        let config = home.appendingPathComponent(".config/booksmart/config.toml")
        let configText = (try? String(contentsOf: config, encoding: .utf8)) ?? ""
        let file = bookmarksFile(config: configText, home: home)
        return parse((try? String(contentsOf: file, encoding: .utf8)) ?? "")
    }

    static func bookmarksFile(config: String, home: URL) -> URL {
        for line in config.split(whereSeparator: \.isNewline) {
            if line.hasPrefix("[") { break }
            guard let match = line.firstMatch(of: #/^\s*bookmarks\s*=\s*["'](.+?)["']/#) else { continue }
            let path = String(match.1)
            return path.hasPrefix("~/")
                ? home.appendingPathComponent(String(path.dropFirst(2))) : URL(fileURLWithPath: path)
        }
        return home.appendingPathComponent(".config/booksmart/bookmarks.toml")
    }

    /// Not a whole TOML parser: `[name]` headers, and the placeholders between
    /// one header and the next.
    static func parse(_ text: String) -> [Item] {
        var found: [(name: String, placeholders: Set<String>)] = []
        for line in text.split(whereSeparator: \.isNewline) {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#") { continue }
            if let header = line.firstMatch(of: #/^\[\s*(?:"([^"]+)"|'([^']+)'|([\w-]+))\s*\]\s*(?:#.*)?$/#) {
                found.append((String(header.1 ?? header.2 ?? header.3 ?? ""), []))
            } else if !found.isEmpty {
                for match in line.matches(of: #/\{(?:[1-9]\d*|\*)\}/#) {
                    found[found.count - 1].placeholders.insert(String(match.0))
                }
            }
        }
        return found.map { name, placeholders in
            // {1} {2} .. then {*}, the order booksmart takes values in
            let ordered = placeholders.sorted {
                (Int($0.dropFirst().dropLast()) ?? .max) < (Int($1.dropFirst().dropLast()) ?? .max)
            }
            return Item(name: name, action: .bookmark(placeholders: ordered))
        }
    }
}
