import AppKit

enum StatusIcon {
    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18))
        image.lockFocus()
        NSColor.labelColor.setFill()
        let circle = NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 14, height: 14))
        circle.fill()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .bold),
            .foregroundColor: NSColor.controlBackgroundColor
        ]
        NSString(string: "p").draw(in: NSRect(x: 6.1, y: 2.2, width: 8, height: 14), withAttributes: attrs)
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}
