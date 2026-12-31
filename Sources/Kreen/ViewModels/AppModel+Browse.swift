import AppKit
import ImageIO

/// What the Browse tab shows of the phone.
extension AppModel {
    /// The items of a folder. `media` is nil when it still has to be asked with `media(in:)`.
    func contents(of folder: String) async throws -> (items: [PhoneItem], media: [String: String]?) {
        #if DEMO
        return (Demo.phoneItems(in: folder), Demo.phoneMedia(in: folder))
        #else
        guard let adb, let serial = selectedSerial else { return ([], [:]) }
        if folder == PhoneFolder.videos { return try await adb.videos(on: serial) }
        return (try await adb.items(in: folder, on: serial), nil)
        #endif
    }

    /// Which items of a folder have a picture to show. Empty if the phone cannot tell.
    func media(in folder: String) async -> [String: String] {
        guard let adb, let serial = selectedSerial else { return [:] }
        return (try? await adb.media(in: folder, on: serial)) ?? [:]
    }

    /// Nil while there is none, or if the row left the screen before its turn.
    func thumbnail(of item: PhoneItem, media: String) async -> NSImage? {
        #if DEMO
        return await Demo.shared.thumbnail(media)
        #else
        guard let adb, let serial = selectedSerial else { return nil }
        let key = "\(serial) \(media) \(item.date.timeIntervalSince1970)" as NSString
        if let cached = thumbnails.object(forKey: key) { return cached }

        // Each one starts a program on the phone, so only a few at a time.
        while thumbnailLoads >= 6 {
            try? await Task.sleep(for: .milliseconds(80))
            if Task.isCancelled { return nil }
        }
        thumbnailLoads += 1
        defer { thumbnailLoads -= 1 }

        guard !Task.isCancelled, let data = try? await adb.thumbnail(of: media, on: serial),
              let small = Self.shrink(data) else { return nil }
        let image = NSImage(cgImage: small, size: .zero)
        thumbnails.setObject(image, forKey: key)
        return image
        #endif
    }

    /// Android's pictures are far bigger than a row needs, and there can be thousands.
    private static func shrink(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: 160] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}
