import AppKit

enum MenuBarIcon {
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let bluetooth = NSBezierPath()
            bluetooth.move(to: NSPoint(x: 2, y: 11.5))
            bluetooth.line(to: NSPoint(x: 9.5, y: 5.5))
            bluetooth.line(to: NSPoint(x: 5.5, y: 2.5))
            bluetooth.line(to: NSPoint(x: 5.5, y: 15.5))
            bluetooth.line(to: NSPoint(x: 9.5, y: 12.5))
            bluetooth.line(to: NSPoint(x: 2, y: 6.5))
            bluetooth.lineWidth = 1.4
            bluetooth.lineCapStyle = .round
            bluetooth.lineJoinStyle = .round
            NSColor.black.setStroke()
            bluetooth.stroke()

            let battery = NSBezierPath(
                roundedRect: NSRect(x: 10.5, y: 4, width: 6, height: 4.2),
                xRadius: 1,
                yRadius: 1
            )
            battery.lineWidth = 1
            battery.stroke()
            NSBezierPath(
                roundedRect: NSRect(x: 16.5, y: 5.2, width: 1, height: 1.8),
                xRadius: 0.4,
                yRadius: 0.4
            ).fill()
            NSBezierPath(
                roundedRect: NSRect(x: 11.5, y: 5.1, width: 3.8, height: 2),
                xRadius: 0.4,
                yRadius: 0.4
            ).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "BlueBattery 蓝牙设备电量"
        return image
    }()
}
