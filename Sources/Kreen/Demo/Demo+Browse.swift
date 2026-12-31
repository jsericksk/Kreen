#if DEMO
import AppKit
import SwiftUI

/// The Browse tab part of the tour, and the invented storage it shows.
extension Demo {
    /// `brief` leaves out sorting and folders, to keep the whole tour short.
    func browseScene(_ model: AppModel, brief: Bool = false) async {
        model.lastFile = nil; model.status = ""; model.statusFile = nil

        caption = "Browse your phone's storage"
        await move(220, 106)
        await click()
        withAnimation(.snappy(duration: 0.2)) { tab = .browse }
        await wait(1.8)

        caption = "Photos and videos with thumbnails"
        await move(54, 192)
        await click()
        phoneFolder = PhoneFolder.camera
        await wait(2.6)

        caption = "Every video on the phone in one list"
        await move(301, 192)
        await click()
        phoneFolder = PhoneFolder.videos
        await wait(2.4)

        if !brief {
            caption = "Sort by date or name"
            await move(343, 152)
            await click()
            UserDefaults.standard.set(PhoneItem.Order.name.rawValue, forKey: "phoneOrder")
            await wait(1.8)
        }

        caption = "Pick files and download them to your Mac"
        let videos = PhoneItem.sorted(Demo.phoneItems(in: PhoneFolder.videos), by: brief ? .date : .name)
        for index in 0..<2 {
            await move(150, 243 + CGFloat(index) * 56, 0.4)
            await click()
            phoneSelection.insert(videos[index])
        }
        await wait(0.5)
        await move(380, 510)
        await click()
        phoneSelection = []
        await download(Array(videos.prefix(2)), bytes: 96_400_000, on: model)
        model.status = "2 items downloaded"
        await wait(1.4)
        if brief { return }

        caption = "Folders ask before downloading"
        model.status = ""
        await move(34, 152)
        await click()
        phoneFolder = PhoneFolder.root
        await wait(1.0)
        let folder = PhoneItem.sorted(Demo.phoneItems(in: PhoneFolder.root), by: .name)[0]
        await move(370, 243)
        await click()
        phoneConfirming = folder
        await wait(1.6)
        await move(370, 504)
        await click()
        phoneConfirming = nil
        await download([folder], bytes: 212_800_000, on: model)
        model.statusFile = folder.name; model.status = "\(folder.name) downloaded"
        await wait(1.8)
        model.status = ""; model.statusFile = nil
        UserDefaults.standard.removeObject(forKey: "phoneOrder")
    }

    private func download(_ items: [PhoneItem], bytes: Int64, on model: AppModel) async {
        var transfer = Transfer(count: items.count, totalBytes: bytes, isDownload: true)
        model.isBusy = true
        let steps = 24
        for step in 1...steps {
            transfer.index = (step - 1) * items.count / steps
            transfer.fileName = items[transfer.index].name
            transfer.sentBytes = bytes * Int64(step) / Int64(steps)
            model.transfer = transfer
            model.showTransferStatus()
            await wait(0.085)
        }
        model.transfer = nil; model.isBusy = false
    }

    static func phoneItems(in folder: String) -> [PhoneItem] {
        let entries: [(String, Int64)] = switch folder {
        case PhoneFolder.camera:
            [("IMG_20261224_2010.jpg", 3_400_000), ("VID_20261223_1845.mp4", 48_200_000),
             ("IMG_20261222_1102.jpg", 2_900_000), ("IMG_20261220_0914.jpg", 3_100_000),
             ("IMG_20261219_1730.jpg", 2_700_000), ("IMG_20261218_1205.jpg", 3_300_000)]
        case PhoneFolder.videos:
            [("VID_20261223_1845.mp4", 48_200_000), ("Birthday party.mp4", 96_400_000),
             ("Beach day.mp4", 61_700_000), ("Screen recording.mp4", 12_300_000),
             ("City lights.mp4", 33_900_000), ("Puppy.mp4", 8_100_000)]
        default:
            [("DCIM", 0), ("Documents", 0), ("Download", 0), ("Movies", 0), ("Music", 0), ("Pictures", 0)]
        }
        return entries.enumerated().map { index, entry in
            PhoneItem(name: entry.0, path: folder + "/" + entry.0, isFolder: entry.1 == 0, size: entry.1,
                      date: Date(timeIntervalSince1970: 1_798_100_000 - Double(index) * 90_000))
        }
    }

    /// Every photo and video has a picture, addressed by its own name.
    static func phoneMedia(in folder: String) -> [String: String] {
        Dictionary(uniqueKeysWithValues: phoneItems(in: folder).filter { !$0.isFolder }.map { ($0.path, $0.name) })
    }

    /// A drawn landscape, after a short wait so that the loading indicator is seen.
    func thumbnail(_ name: String) async -> NSImage? {
        let seed = name.unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) } & 0xFFFF
        await wait(0.5 + Double(seed % 7) / 10)
        let hue = CGFloat(seed % 100) / 100
        return NSImage(size: NSSize(width: 80, height: 80), flipped: false) { frame in
            NSGradient(starting: NSColor(hue: hue, saturation: 0.35, brightness: 0.95, alpha: 1),
                       ending: NSColor(hue: hue, saturation: 0.75, brightness: 0.55, alpha: 1))!
                .draw(in: frame, angle: 90)
            NSColor(white: 1, alpha: 0.85).setFill()
            NSBezierPath(ovalIn: NSRect(x: 12 + seed % 44, y: 48, width: 16, height: 16)).fill()
            NSColor(hue: hue, saturation: 0.7, brightness: 0.28, alpha: 1).setFill()
            let hills = NSBezierPath()
            hills.move(to: .zero)
            hills.line(to: NSPoint(x: 24 + seed % 14, y: 46))
            hills.line(to: NSPoint(x: 44, y: 24))
            hills.line(to: NSPoint(x: 60, y: 38))
            hills.line(to: NSPoint(x: 80, y: 0))
            hills.fill()
            return true
        }
    }
}
#endif
