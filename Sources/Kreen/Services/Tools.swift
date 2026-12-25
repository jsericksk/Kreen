import Foundation

/// Locates the command line programs the app depends on.
enum Tools {
    static var adb: String? {
        let home = NSHomeDirectory()
        let env = ProcessInfo.processInfo.environment
        return firstExecutable([
            env["ANDROID_HOME"].map { $0 + "/platform-tools/adb" },
            home + "/Library/Android/sdk/platform-tools/adb",
            "/opt/homebrew/bin/adb",
            "/usr/local/bin/adb",
        ])
    }

    static var scrcpy: String? {
        firstExecutable(["/opt/homebrew/bin/scrcpy", "/usr/local/bin/scrcpy"])
    }

    private static func firstExecutable(_ paths: [String?]) -> String? {
        paths.compactMap { $0 }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }
}
