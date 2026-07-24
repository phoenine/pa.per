import AppKit

enum StatusIcon {
    static func make() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18))
        image.lockFocus()

        NSColor.white.setFill()
        let circle = NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 14, height: 14))
        circle.fill()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10.8, weight: .heavy),
            .foregroundColor: NSColor.black
        ]
        NSString(string: "P").draw(in: NSRect(x: 5.35, y: 2.65, width: 8, height: 12), withAttributes: attrs)
        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}
