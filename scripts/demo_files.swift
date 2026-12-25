import AppKit

// Draws the invented phone screenshots used by the demo, into the folder given as argument.

let out = CommandLine.arguments[1]
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(red: r, green: g, blue: b, alpha: 1) }
func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ c: NSColor = .white, _ w: NSFont.Weight = .semibold) {
    s.draw(at: NSPoint(x: x, y: y), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: c])
}
func box(_ r: NSRect, _ c: NSColor, _ radius: CGFloat = 36) { c.setFill(); NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill() }

func screen(_ name: String, _ top: NSColor, _ bottom: NSColor, _ draw: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 720, pixelsHigh: 1560, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGradient(starting: bottom, ending: top)!.draw(in: NSRect(x: 0, y: 0, width: 720, height: 1560), angle: 90)
    text("9:41", 50, 1480, 36)
    draw()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + name))
}

let white = NSColor.white.withAlphaComponent(0.16)
screen("weather.png", color(0.16, 0.42, 0.78), color(0.45, 0.72, 0.95)) {
    text("Lisbon", 60, 1290, 72); text("24°", 60, 1040, 220, .white, .thin); text("Sunny", 70, 980, 48)
    for (i, d) in ["Mon  26°", "Tue  23°", "Wed  21°", "Thu  25°"].enumerated() {
        box(NSRect(x: 50, y: 700 - CGFloat(i) * 170, width: 620, height: 140), white); text(d, 90, 745 - CGFloat(i) * 170, 44)
    }
}
screen("chat.png", color(0.10, 0.11, 0.14), color(0.13, 0.15, 0.19)) {
    text("Design team", 60, 1350, 56)
    for (i, m) in ["Lunch at noon?", "Sounds great!", "The mockups are in", "Love the new colors", "Ship it 🚀"].enumerated() {
        let mine = i % 2 == 1
        box(NSRect(x: mine ? 180 : 50, y: 1130 - CGFloat(i) * 190, width: 490, height: 140), mine ? color(0.72, 0.15, 0.18) : white)
        text(m, mine ? 220 : 90, 1175 - CGFloat(i) * 190, 40)
    }
}
screen("music.png", color(0.25, 0.10, 0.35), color(0.08, 0.05, 0.12)) {
    NSGradient(starting: color(0.95, 0.45, 0.35), ending: color(0.55, 0.20, 0.65))!.draw(in: NSBezierPath(roundedRect: NSRect(x: 80, y: 720, width: 560, height: 560), xRadius: 40, yRadius: 40), angle: 45)
    text("Night Drive", 80, 600, 60); text("The Fictionals", 80, 530, 40, .white.withAlphaComponent(0.6))
    box(NSRect(x: 80, y: 450, width: 560, height: 10), white, 5); box(NSRect(x: 80, y: 450, width: 260, height: 10), .white, 5)
    box(NSRect(x: 290, y: 220, width: 140, height: 140), .white, 70)
}
screen("recipe.png", color(0.96, 0.66, 0.28), color(0.86, 0.33, 0.25)) {
    text("Today's recipe", 60, 1330, 56)
    box(NSRect(x: 60, y: 720, width: 600, height: 560), white); text("🍝", 190, 860, 240)
    text("Tomato pasta", 60, 610, 60)
    for (i, s) in ["25 minutes", "2 servings", "Easy"].enumerated() { box(NSRect(x: 60, y: 450 - CGFloat(i) * 140, width: 600, height: 110), white); text(s, 100, 480 - CGFloat(i) * 140, 40) }
}
screen("fitness.png", color(0.05, 0.20, 0.18), color(0.02, 0.08, 0.08)) {
    text("Activity", 60, 1330, 64)
    let ring = NSBezierPath(); ring.appendArc(withCenter: NSPoint(x: 360, y: 960), radius: 240, startAngle: 90, endAngle: -180, clockwise: true)
    ring.lineWidth = 60; ring.lineCapStyle = .round; color(0.3, 0.85, 0.6).setStroke(); ring.stroke()
    text("8,412", 230, 940, 96); text("steps", 310, 880, 40)
    for (i, h) in [180, 320, 240, 400, 300, 460, 350].enumerated() { box(NSRect(x: 70 + CGFloat(i) * 87, y: 140, width: 60, height: CGFloat(h)), color(0.3, 0.85, 0.6), 14) }
}
screen("photos.png", color(0.09, 0.09, 0.10), color(0.09, 0.09, 0.10)) {
    text("Holiday", 60, 1350, 64)
    let hues: [CGFloat] = [0.55, 0.08, 0.33, 0.95, 0.6, 0.12, 0.45, 0.02, 0.7, 0.15, 0.5, 0.9]
    for (i, h) in hues.enumerated() {
        let r = NSRect(x: 40 + CGFloat(i % 3) * 218, y: 1040 - CGFloat(i / 3) * 280, width: 200, height: 260)
        NSGradient(starting: NSColor(hue: h, saturation: 0.7, brightness: 0.55, alpha: 1), ending: NSColor(hue: h, saturation: 0.4, brightness: 0.95, alpha: 1))!.draw(in: NSBezierPath(roundedRect: r, xRadius: 18, yRadius: 18), angle: 90)
    }
}
