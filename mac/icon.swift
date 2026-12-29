// Draws the app icon: a tile with a text cursor on it, and nothing else.
// `swift mac/icon.swift <out.png>` writes it at 1024px.

import AppKit

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor(white: 0.97, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).fill()
NSColor(white: 0.1, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 484, y: 312, width: 56, height: 400), xRadius: 28, yRadius: 28).fill()
try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
