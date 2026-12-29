import AppKit
import BareMinimumCore

/// The sizes, all in one place.
private enum Size {
    static let width: CGFloat = 800
    static let queryFont: CGFloat = 40
    static let rowFont: CGFloat = 30
    static let query: CGFloat = 84
    static let row: CGFloat = 60
    static let icon: CGFloat = 44
    static let padding: CGFloat = 12
    static let rows = 8
}

final class LauncherPanel: NSPanel, NSTextFieldDelegate, NSWindowDelegate {
    private let field = NSTextField()
    private let list = FlippedView()
    private var items: [Item] = []
    private var results: [Item] = []
    private var selected = 0
    /// The bookmark whose placeholders are being typed in, if one is.
    private var asking: Item?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Size.width, height: Size.query),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .modalPanel
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false
        animationBehavior = .none
        delegate = self

        let background = NSVisualEffectView()
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 20
        background.layer?.masksToBounds = true
        contentView = background

        field.font = .systemFont(ofSize: Size.queryFont, weight: .light)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        background.addSubview(field)
        background.addSubview(list)
    }

    // borderless windows can't take the keyboard unless they say so
    override var canBecomeKey: Bool { true }

    func toggle() {
        if isVisible { hide() } else { show() }
    }

    /// Reads everything afresh each time, so there's no index to go stale.
    func show(message: String? = nil) {
        items = Launcher.items()
        asking = nil
        field.stringValue = ""
        field.placeholderString = nil
        refresh(message: message)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(field)
    }

    private func hide() {
        orderOut(nil)
    }

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    // MARK: Keys

    func controlTextDidChange(_ notification: Notification) {
        if asking == nil { refresh() }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
        switch command {
        case #selector(moveUp(_:)): move(-1)
        case #selector(moveDown(_:)): move(1)
        case #selector(insertTab(_:)): move(1)
        case #selector(insertBacktab(_:)): move(-1)
        case #selector(insertNewline(_:)): choose()
        case #selector(cancelOperation(_:)): asking == nil ? hide() : show()
        default: return false
        }
        return true
    }

    private func move(_ by: Int) {
        guard asking == nil, !results.isEmpty else { return }
        selected = (selected + by + results.count) % results.count
        draw()
    }

    private func choose() {
        if let asking {
            let values = field.stringValue.split(whereSeparator: \.isWhitespace).map(String.init)
            if !values.isEmpty { run(asking, values: values) }
            return
        }
        guard results.indices.contains(selected) else { return }
        let item = results[selected]
        if case .bookmark(let placeholders) = item.action, !placeholders.isEmpty {
            asking = item
            results = [item]
            selected = 0
            field.stringValue = ""
            field.placeholderString = placeholders.joined(separator: " ")
            draw()
        } else {
            run(item)
        }
    }

    private func run(_ item: Item, values: [String] = []) {
        hide()
        Launcher.run(item, values: values) { [weak self] in self?.show(message: $0) }
    }

    // MARK: Drawing

    private func refresh(message: String? = nil) {
        results = message == nil
            ? Array(search(field.stringValue, in: items, lastUsed: Launcher.lastUsed).prefix(Size.rows)) : []
        selected = 0
        draw(message: message)
    }

    private func draw(message: String? = nil) {
        var rows = results.enumerated().map { index, item in
            RowView(text: item.name, icon: icon(item), selected: index == selected) { [weak self] in
                self?.selected = index
                self?.choose()
            }
        }
        if let message {
            let icon = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
            rows = [RowView(text: message, icon: icon, selected: false) {}]
        }

        let listHeight = rows.isEmpty ? 0 : CGFloat(rows.count) * Size.row + Size.padding
        resize(height: Size.query + listHeight)
        let inner = Size.width - 2 * Size.padding
        list.frame = NSRect(x: Size.padding, y: 0, width: inner, height: listHeight)
        list.subviews = rows
        for (index, row) in rows.enumerated() {
            row.frame = NSRect(x: 0, y: CGFloat(index) * Size.row, width: inner, height: Size.row)
        }
        let fieldHeight = field.intrinsicContentSize.height
        field.frame = NSRect(
            x: 2 * Size.padding, y: listHeight + (Size.query - fieldHeight) / 2,
            width: Size.width - 4 * Size.padding, height: fieldHeight)
    }

    /// Keeps the top edge still as the list grows and shrinks.
    private func resize(height: CGFloat) {
        var top = frame.maxY
        var x = frame.minX
        if !isVisible, let screen = NSScreen.main?.visibleFrame {
            top = screen.maxY - screen.height * 0.18
            x = screen.midX - Size.width / 2
        }
        setFrame(NSRect(x: x, y: top - height, width: Size.width, height: height), display: true)
        invalidateShadow()
    }

    private func icon(_ item: Item) -> NSImage? {
        switch item.action {
        case .app(let url): NSWorkspace.shared.icon(forFile: url.path)
        case .bookmark: NSImage(systemSymbolName: "bookmark.fill", accessibilityDescription: "Bookmark")
        case .lock: NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "Lock")
        }
    }

    private final class FlippedView: NSView {
        override var isFlipped: Bool { true }
    }

    private final class RowView: NSView {
        private let clicked: () -> Void

        init(text: String, icon: NSImage?, selected: Bool, clicked: @escaping () -> Void) {
            self.clicked = clicked
            super.init(frame: .zero)
            wantsLayer = true
            layer?.cornerRadius = 12
            layer?.backgroundColor = selected ? NSColor.controlAccentColor.cgColor : nil

            let color: NSColor = selected ? .white : .labelColor
            let image = NSImageView()
            image.image = icon
            image.contentTintColor = color
            image.symbolConfiguration = .init(pointSize: Size.rowFont * 0.85, weight: .regular)
            image.imageScaling = .scaleProportionallyUpOrDown
            // symbols fill their frame, app icons come with a margin
            let inset: CGFloat = icon?.isTemplate == true ? 7 : 0
            image.frame = NSRect(
                x: Size.padding, y: (Size.row - Size.icon) / 2, width: Size.icon, height: Size.icon
            ).insetBy(dx: inset, dy: inset)
            addSubview(image)

            let label = NSTextField(labelWithString: text)
            label.font = .systemFont(ofSize: Size.rowFont)
            label.textColor = color
            label.lineBreakMode = .byTruncatingTail
            let height = label.intrinsicContentSize.height
            let x = 2 * Size.padding + Size.icon
            label.frame = NSRect(
                x: x, y: (Size.row - height) / 2, width: Size.width - 3 * Size.padding - x, height: height)
            addSubview(label)
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }
        override func mouseDown(with event: NSEvent) {}
        override func mouseUp(with event: NSEvent) { clicked() }
    }
}
