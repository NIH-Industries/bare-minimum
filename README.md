# Bare Minimum

A macOS launcher from NIH Industries. ⌘Space, type a bit, Return. It does three
things:

- opens **apps**
- opens [booksmart](https://github.com/markryall/booksmart) **bookmarks**
- **locks** the screen

It doesn't search files or contacts, do sums, or have settings. The text is big.

## Install

```sh
brew trust nih-industries/tap
brew install --cask nih-industries/tap/bare-minimum
open "/Applications/Bare Minimum.app"
```

Or build it yourself, which needs Xcode: `make install`.

Its menu bar icon has Open, Start at Login and Quit.

It needs macOS 14 or later and no permissions. ⌘Space has to be free: turn off
Spotlight's in System Settings › Keyboard › Keyboard Shortcuts, and quit any
other launcher that uses it.

## Keys

| key | does |
|---|---|
| ⌘Space | show or hide |
| type | filter: `chr` or `gc` for Google Chrome, `mail work` for mail-work |
| ↑ ↓, Tab, ⌃N ⌃P | select |
| Return | open it |
| Esc | go away (or back, when a bookmark is asking for values) |

Equally good matches are ordered by which you used last.

A bookmark with `{1}` or `{*}` in its url asks for the values: type them with
spaces between and press Return.

## Where things come from

Apps are whatever is in `/Applications`, `~/Applications` and the system's own
app folders, or one folder down in them. Symlinks count, so to add an app that
lives somewhere else, link it into `~/Applications`. Everything is read again
each time the launcher opens, so new apps and bookmarks are just there.

`BareMinimum --list <query>` prints what a query finds.

Locking uses a private macOS call (`SACLockScreenImmediate`), as there isn't a
public one.

## Licence

[MIT](LICENSE)
