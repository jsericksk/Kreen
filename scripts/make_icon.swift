// Draws Kreen's icon and writes the PNG sizes into the .iconset folder given as argument.
import AppKit

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func rounded(_ rect: NSRect, _ radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

/// Everything is drawn on a 1024-point canvas.
func draw() {
    let tile = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    NSGradient(colors: [color(0x0A0A0C), color(0x26262B)])!.draw(in: tile, angle: 90)

    // Viewfinder corners.
    color(0xC22A32).setStroke()
    for (x, y, dx, dy) in [(212.0, 812.0, 1.0, -1.0), (812, 812, -1, -1), (212, 212, 1, 1), (812, 212, -1, 1)] {
        let corner = NSBezierPath()
        corner.move(to: NSPoint(x: x, y: y + dy * 116))
        corner.appendArc(from: NSPoint(x: x, y: y), to: NSPoint(x: x + dx * 116, y: y), radius: 56)
        corner.line(to: NSPoint(x: x + dx * 116, y: y))
        corner.lineWidth = 36
        corner.lineCapStyle = .round
        corner.stroke()
    }

    // Phone, centered and clear of the corners around it.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x000000, 0.35)
    shadow.shadowBlurRadius = 40
    shadow.shadowOffset = NSSize(width: 0, height: -18)
    shadow.set()
    color(0xFFFFFF).setFill()
    rounded(NSRect(x: 387, y: 297, width: 250, height: 430), 54).fill()
    NSGraphicsContext.restoreGraphicsState()

    color(0x121214).setFill()
    rounded(NSRect(x: 408, y: 318, width: 208, height: 388), 36).fill()
    color(0xFFFFFF).setFill()
    rounded(NSRect(x: 476, y: 668, width: 72, height: 20), 10).fill()

    // Record button, in the middle of the icon.
    color(0xFFFFFF, 0.95).setStroke()
    let ring = NSBezierPath(ovalIn: NSRect(x: 442, y: 442, width: 140, height: 140))
    ring.lineWidth = 14
    ring.stroke()
    color(0xC22A32).setFill()
    NSBezierPath(ovalIn: NSRect(x: 464, y: 464, width: 96, height: 96)).fill()
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        draw()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!
            .write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
    }
}
