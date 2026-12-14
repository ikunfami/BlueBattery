import AppKit

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon.png"
let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
NSGraphicsContext.current?.imageInterpolation = .high

let backgroundRect = NSRect(x: 42, y: 42, width: 940, height: 940)
let backgroundPath = NSBezierPath(roundedRect: backgroundRect, xRadius: 220, yRadius: 220)
let gradient = NSGradient(
    colors: [
        NSColor(calibratedRed: 0.20, green: 0.58, blue: 1.0, alpha: 1),
        NSColor(calibratedRed: 0.04, green: 0.29, blue: 0.82, alpha: 1)
    ]
)!
gradient.draw(in: backgroundPath, angle: -90)

let highlight = NSBezierPath(
    ovalIn: NSRect(x: 150, y: 500, width: 650, height: 400)
)
NSColor.white.withAlphaComponent(0.08).setFill()
highlight.fill()

let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.2)
shadow.shadowBlurRadius = 18
shadow.shadowOffset = NSSize(width: 0, height: -8)
shadow.set()

func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
    NSPoint(x: 352 + (x - 7) * 32, y: 340 + (22 - y) * 28)
}

let bluetooth = NSBezierPath()
bluetooth.move(to: point(7, 7))
bluetooth.line(to: point(17, 17))
bluetooth.line(to: point(12, 22))
bluetooth.line(to: point(12, 2))
bluetooth.line(to: point(17, 7))
bluetooth.line(to: point(7, 17))
bluetooth.lineWidth = 52
bluetooth.lineCapStyle = .round
bluetooth.lineJoinStyle = .round
NSColor.white.setStroke()
bluetooth.stroke()

shadow.shadowBlurRadius = 10
shadow.shadowOffset = NSSize(width: 0, height: -4)
shadow.set()

let batteryRect = NSRect(x: 352, y: 150, width: 320, height: 130)
let battery = NSBezierPath(roundedRect: batteryRect, xRadius: 30, yRadius: 30)
battery.lineWidth = 26
NSColor.white.setStroke()
battery.stroke()

let terminal = NSBezierPath(
    roundedRect: NSRect(x: 682, y: 190, width: 34, height: 50),
    xRadius: 10,
    yRadius: 10
)
NSColor.white.setFill()
terminal.fill()

let fill = NSBezierPath(
    roundedRect: NSRect(x: 386, y: 184, width: 244, height: 62),
    xRadius: 16,
    yRadius: 16
)
NSColor(calibratedRed: 0.38, green: 0.88, blue: 0.54, alpha: 1).setFill()
fill.fill()

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let representation = NSBitmapImageRep(data: tiff),
      let data = representation.representation(using: .png, properties: [:]) else {
    exit(1)
}

try data.write(to: URL(fileURLWithPath: outputPath))
