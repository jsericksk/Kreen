import Foundation

/// Builds scrcpy processes that use the same adb as the app.
enum Scrcpy {
    static func process(_ path: String, adb: String, arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["ADB"] = adb
        process.environment = environment
        return process
    }
}
