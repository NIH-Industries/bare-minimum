import Foundation

/// Something the launcher can do.
public struct Item: Equatable {
    public enum Action: Equatable {
        case app(URL)
        /// `placeholders` are the `{1}` `{2}`.. `{*}` its urls need values for.
        case bookmark(placeholders: [String])
        case lock
    }

    public let name: String
    public let action: Action

    public init(name: String, action: Action) {
        self.name = name
        self.action = action
    }

    public static let lock = Item(name: "Lock", action: .lock)

    /// Identifies the item between runs, for remembering when it was last used.
    public var id: String {
        switch action {
        case .app(let url): "app:\(url.path)"
        case .bookmark: "bookmark:\(name)"
        case .lock: "lock"
        }
    }
}
