import Foundation

struct Device: Identifiable, Hashable {
    let serial: String
    let state: String
    let model: String
    /// The phone's own serial number, the same however it is connected.
    var hardwareID: String?

    var id: String { serial }
    var isReady: Bool { state == "device" }
    var isWireless: Bool { serial.contains("._adb") || serial.contains(":") }

    /// adb lists a phone once per connection; this keeps one entry per phone.
    /// USB wins because it is faster, then the one already selected, so that it does not jump around.
    static func onePerPhone(_ devices: [Device], selected: String?) -> [Device] {
        func rank(_ device: Device) -> Int {
            (device.isReady ? 4 : 0) + (device.isWireless ? 0 : 2) + (device.serial == selected ? 1 : 0)
        }
        var result: [Device] = []
        for device in devices {
            guard let id = device.hardwareID,
                  let index = result.firstIndex(where: { $0.hardwareID == id }) else {
                result.append(device)
                continue
            }
            if rank(device) > rank(result[index]) { result[index] = device }
        }
        return result
    }
}
