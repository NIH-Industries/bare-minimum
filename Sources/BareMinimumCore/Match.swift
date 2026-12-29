import Foundation

/// How well a query matches a name, worst to best.
public enum Match: Int, Comparable {
    case inside, initials, wordStart, prefix, exact

    public static func < (a: Match, b: Match) -> Bool { a.rawValue < b.rawValue }

    /// Every space-separated word of the query has to match; the worst one
    /// counts. Nil when it doesn't match (an empty query doesn't either).
    public static func of(_ query: String, in name: String) -> Match? {
        let query = fold(query.trimmingCharacters(in: .whitespaces))
        guard !query.isEmpty else { return nil }
        if let whole = word(Array(query), in: name) { return whole }
        let words = query.split(separator: " ")
        guard words.count > 1 else { return nil }
        var worst = Match.exact
        for each in words {
            guard let match = word(Array(each), in: name) else { return nil }
            worst = min(worst, match)
        }
        return worst
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static func word(_ query: [Character], in name: String) -> Match? {
        let original = Array(name)
        let folded = original.map { fold(String($0)).first ?? $0 }
        if folded == query { return .exact }
        if folded.starts(with: query) { return .prefix }

        let starts = original.indices.filter { isWordStart(original, $0) }
        if starts.contains(where: { folded[$0...].starts(with: query) }) { return .wordStart }
        if initials(query[...], folded, from: 0, starts: Set(starts)) { return .initials }

        let inside = folded.indices.contains { folded[$0...].starts(with: query) }
        return inside ? .inside : nil
    }

    private static func isWordStart(_ name: [Character], _ i: Int) -> Bool {
        guard name[i].isLetter || name[i].isNumber else { return false }
        guard i > 0 else { return true }
        let before = name[i - 1]
        return !(before.isLetter || before.isNumber) || (before.isLowercase && name[i].isUppercase)
    }

    /// Whether the query is made of the beginnings of words, in order: `gchr`
    /// for Google Chrome, `mw` for mail-work.
    private static func initials(
        _ query: ArraySlice<Character>, _ name: [Character], from: Int, starts: Set<Int>
    ) -> Bool {
        guard !query.isEmpty else { return true }
        for start in starts.sorted() where start >= from {
            var length = 0
            while length < query.count, start + length < name.count,
                name[start + length] == query[query.startIndex + length]
            {
                length += 1
                if initials(query.dropFirst(length), name, from: start + length, starts: starts) {
                    return true
                }
            }
        }
        return false
    }
}

/// The items matching `query`, best first; equally good ones go by most
/// recently used, then by name. An empty query lists everything that way.
public func search(_ query: String, in items: [Item], lastUsed: [String: Double] = [:]) -> [Item] {
    let everything = query.allSatisfy(\.isWhitespace)
    return items
        .compactMap { item -> (item: Item, match: Match, used: Double)? in
            guard let match = everything ? .exact : Match.of(query, in: item.name) else { return nil }
            return (item, match, lastUsed[item.id] ?? 0)
        }
        .sorted { a, b in
            if a.match != b.match { return a.match > b.match }
            if a.used != b.used { return a.used > b.used }
            return a.item.name.localizedCaseInsensitiveCompare(b.item.name) == .orderedAscending
        }
        .map(\.item)
}
