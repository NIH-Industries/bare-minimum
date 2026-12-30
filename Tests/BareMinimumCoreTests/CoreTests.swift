import Foundation
import Testing

@testable import BareMinimumCore

private func app(_ name: String) -> Item {
    Item(name: name, action: .app(URL(fileURLWithPath: "/Applications/\(name).app")))
}

@Test(arguments: [
    ("lock", "Lock", Match.exact),
    ("goo", "Google Chrome", .prefix),
    ("chrome", "Google Chrome", .wordStart),
    ("term", "WezTerm", .wordStart),
    ("gchr", "Google Chrome", .initials),
    ("mw", "mail-work", .initials),
    ("mail work", "mail-work", .wordStart),
    ("work mail", "mail-work", .wordStart),
    ("rome", "Google Chrome", .inside),
    ("cafe", "Café", .exact),
])
func matches(query: String, name: String, expected: Match) {
    #expect(Match.of(query, in: name) == expected)
}

@Test(arguments: [("gme", "Google Chrome"), ("zed", "Safari"), ("mail zed", "mail-work"), ("", "Zed")])
func doesNotMatch(query: String, name: String) {
    #expect(Match.of(query, in: name) == nil)
}

@Test func betterMatchesComeFirstThenRecentThenName() {
    let items = [app("Unlock"), app("Logic Pro"), app("Look"), Item.lock]
    #expect(search("lo", in: items).map(\.name) == ["Lock", "Logic Pro", "Look", "Unlock"])
    #expect(search("lo", in: items, lastUsed: [app("Look").id: 5]).map(\.name)
        == ["Look", "Lock", "Logic Pro", "Unlock"])
    #expect(search(" ", in: items, lastUsed: ["lock": 5]).map(\.name)
        == ["Lock", "Logic Pro", "Look", "Unlock"])
}

@Test func readsBookmarkNamesAndPlaceholders() {
    let items = Booksmart.parse(
        """
        # [not-this] {1}
        [docs]
        space = "Home"
        url = "https://docs.example.com"

        ["two words"]  # comment
        url = [
          "https://a.example.com/{*}",
          "https://b.example.com/{2}/{1}/{1}",
        ]
        """)
    #expect(items == [
        Item(name: "docs", action: .bookmark(placeholders: [])),
        Item(name: "two words", action: .bookmark(placeholders: ["{1}", "{2}", "{*}"])),
    ])
}

@Test func findsTheBookmarksFile() {
    let home = URL(fileURLWithPath: "/home/me")
    #expect(Booksmart.bookmarksFile(config: "bookmarks = \"~/b.toml\"", home: home).path == "/home/me/b.toml")
    #expect(Booksmart.bookmarksFile(config: "", home: home).path
        == "/home/me/.config/booksmart/bookmarks.toml")
}

@Test func scansOneFolderDeepAndFollowsSymlinks() throws {
    let files = FileManager.default
    let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? files.removeItem(at: root) }
    for path in ["A.app/Contents/Inner.app", "Utilities/B.app", "Utilities/deep/C.app", "elsewhere/x/D.app"] {
        try files.createDirectory(at: root.appendingPathComponent(path), withIntermediateDirectories: true)
    }
    try files.createSymbolicLink(
        at: root.appendingPathComponent("Dee.app"), withDestinationURL: root.appendingPathComponent("elsewhere/x/D.app"))
    #expect(Set(Apps.scan([root, root]).map(\.name)) == ["A", "B", "Dee"])
}

@Test func findsSafari() {
    let home = FileManager.default.homeDirectoryForCurrentUser
    #expect(Apps.scan(Apps.folders(home: home)).filter { $0.name == "Safari" }.count == 1)
}
