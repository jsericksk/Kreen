#if DEMO
import AppKit

/// Saves the app's own windows as numbered frames. Needs no screen recording permission.
extension Demo {
    func capture(_ folder: URL) async {
        let queue = DispatchQueue(label: "png")
        let group = DispatchGroup()
        let start = Date()
        var count = 0
        while recording {
            if let image = composite() {
                let name = String(format: "%05d.png", count)
                count += 1
                frames.append((name, Date().timeIntervalSince(start)))
                queue.async(group: group) {
                    let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                    try? data?.write(to: folder.appendingPathComponent(name))
                }
            }
            try? await Task.sleep(for: .milliseconds(40))
        }
        await withCheckedContinuation { done in
            group.notify(queue: queue) { done.resume() }
        }
    }

    /// The window (and its sheet, if any) on a dark canvas with the caption below.
    private func composite() -> CGImage? {
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.sheetParent == nil && $0.frame.width > 300 }) else { return nil }
        func snapshot(_ w: NSWindow) -> CGImage? {
            CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(w.windowNumber), [.boundsIgnoreFraming, .bestResolution])
        }
        let width = 1000, height = 1240
        // Now and then the system hands over a picture of the wrong size, which would show as a jump.
        guard let main = snapshot(window), main.width == Int(window.frame.width * window.backingScaleFactor),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(CGColor(srgbRed: 0.09, green: 0.07, blue: 0.08, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let scale = CGFloat(main.width) / window.frame.width
        let origin = CGPoint(x: (CGFloat(width) - CGFloat(main.width)) / 2, y: CGFloat(height - 40) - CGFloat(main.height))
        context.draw(main, in: CGRect(x: origin.x, y: origin.y, width: CGFloat(main.width), height: CGFloat(main.height)))
        if let sheet = window.attachedSheet, let image = snapshot(sheet) {
            context.draw(image, in: CGRect(x: origin.x + (sheet.frame.minX - window.frame.minX) * scale,
                                           y: origin.y + (sheet.frame.minY - window.frame.minY) * scale,
                                           width: CGFloat(image.width), height: CGFloat(image.height)))
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 36, weight: .semibold), .foregroundColor: NSColor.white]
        let size = caption.size(withAttributes: attributes)
        caption.draw(at: NSPoint(x: (CGFloat(width) - size.width) / 2, y: (origin.y - size.height) / 2), withAttributes: attributes)
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()
    }
}
#endif
