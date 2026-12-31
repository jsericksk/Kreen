#if DEMO
import AppKit
import Observation
import SwiftUI

/// Scripted tour of the app with a made-up phone and files, recorded for the README.
/// Only compiled by `scripts/make_demo.sh`.
@MainActor @Observable
final class Demo {
    static let shared = Demo()
    var tab = ContentView.Tab.controls
    var phoneFolder = PhoneFolder.root
    var phoneSelection: Set<PhoneItem> = []
    var phoneConfirming: PhoneItem?
    var selecting = false
    var selection: Set<URL> = []
    var dropHover = false
    var cursor = CGPoint(x: 400, y: 500)
    var ripple = 0
    var dragging: String?
    var wifi = false
    @ObservationIgnored var caption = ""
    @ObservationIgnored var frames: [(String, Double)] = []
    @ObservationIgnored var recording = true

    // Cursor targets are window coordinates: adjust them when the layout changes.
    func move(_ x: CGFloat, _ y: CGFloat, _ seconds: Double = 0.55) async {
        withAnimation(.easeInOut(duration: seconds)) { cursor = CGPoint(x: x, y: y) }
        await wait(seconds + 0.1)
    }
    func click() async { ripple += 1; await wait(0.18) }
    func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }

    func run(_ model: AppModel) async {
        let env = ProcessInfo.processInfo.environment
        let root = URL(fileURLWithPath: env["KREEN_DEMO"]!)
        let files = root.appendingPathComponent("files", isDirectory: true)
        model.folder = files
        model.showPreview = false
        model.devices = [Device(serial: "192.168.0.10:5555", state: "device", model: "Pixel 9 Pro")]
        model.selectedSerial = "192.168.0.10:5555"
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first { $0.isVisible }?.makeKeyAndOrderFront(nil)
        caption = "Your Android on the Mac"
        await wait(1.5)
        let capture = Task { await self.capture(root.appendingPathComponent("frames")) }
        await wait(1.6)

        // `make_demo.sh <scene>` records only that part.
        if let scene = env["KREEN_DEMO_SCENE"], !scene.isEmpty {
            switch scene {
            case "browse": await browseScene(model)
            case "settings": await settingsScene(model)
            default: exit(1)
            }
            await wait(0.8)
            await finish(capture, in: root)
        }

        caption = "Take screenshots with one click"
        await move(82, 270)
        await click()
        model.status = "Capturing screen…"; model.isBusy = true
        await wait(0.6)
        let shot = "Screenshot 2026-12-25 10.24.08.png"
        try? FileManager.default.copyItem(at: root.appendingPathComponent("new-shot.png"), to: files.appendingPathComponent(shot))
        model.isBusy = false
        model.statusFile = shot; model.status = "Screenshot saved: \(shot)"
        await wait(1.8)

        caption = "Record the screen"
        await move(220, 270)
        await click()
        model.statusFile = nil; model.status = "Recording…"; model.recordingStart = .now
        await wait(2.8)
        await click()
        model.recordingStart = nil
        let video = "Recording 2026-12-25 10.24.31.mp4"
        model.statusFile = video; model.status = "Video saved: \(video)"
        await wait(1.6)

        caption = "Drag and drop files to your phone"
        model.status = ""; model.statusFile = nil
        await move(405, 515, 0.5)
        dragging = "holiday-video.mp4"
        await wait(0.4)
        await move(220, 405, 1.0)
        dropHover = true
        await wait(0.7)
        dragging = nil; dropHover = false
        var transfer = Transfer(count: 1, totalBytes: 184_300_000)
        transfer.fileName = "holiday-video.mp4"
        model.transfer = transfer; model.isBusy = true
        await move(360, 470, 0.4)
        for step in 1...40 {
            transfer.sentBytes = transfer.totalBytes * Int64(step) / 40
            model.transfer = transfer
            model.status = "Sending holiday-video.mp4 (1/1) · \(step * 100 / 40)%"
            await wait(0.085)
        }
        model.transfer = nil; model.isBusy = false
        model.statusFile = "holiday-video.mp4"; model.status = "holiday-video.mp4 sent"
        await wait(1.6)

        await browseScene(model, brief: true)

        caption = "Keep your captures in one place"
        await move(354, 106)
        await click()
        model.status = ""; model.statusFile = nil
        model.reloadFiles()
        withAnimation(.snappy(duration: 0.2)) { tab = .files }
        await wait(2.0)
        caption = "Select several files to clean up"
        await move(392, 141)
        await click()
        selecting = true
        await wait(0.6)
        model.reloadFiles()
        for (index, point) in [(1, CGPoint(x: 318, y: 225)), (2, CGPoint(x: 118, y: 430))] {
            await move(point.x, point.y)
            await click()
            if model.savedFiles.indices.contains(index) { selection.insert(model.savedFiles[index].url) }
            await wait(0.2)
        }
        await wait(1.4)
        selecting = false; selection = []

        caption = "Pair over Wi-Fi with a QR code"
        await move(86, 106)
        await click()
        withAnimation(.snappy(duration: 0.2)) { tab = .controls }
        await wait(0.4)
        await move(364, 53)
        await click()
        wifi = true
        await wait(3.0)
        wifi = false
        await wait(0.5)

        caption = "Screenshots · Recording · Mirroring · File transfer"
        await move(360, 270, 0.6)
        await wait(2.0)

        await finish(capture, in: root)
    }

    /// Writes down how long each frame lasts, for ffmpeg, and quits.
    private func finish(_ capture: Task<Void, Never>, in root: URL) async {
        recording = false
        await capture.value
        var list = ""
        for (index, frame) in frames.enumerated() {
            let next = index + 1 < frames.count ? frames[index + 1].1 : frame.1 + 0.05
            list += "file '\(frame.0)'\nduration \(next - frame.1)\n"
        }
        list += "file '\(frames.last!.0)'\n"
        try? list.write(to: root.appendingPathComponent("frames/list.txt"), atomically: true, encoding: .utf8)
        exit(0)
    }
}

#endif
