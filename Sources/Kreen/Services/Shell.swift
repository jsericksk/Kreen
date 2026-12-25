import Foundation

enum Shell {
    /// Runs a program to completion, off the main thread, and returns its stdout.
    static func run(_ executable: String, _ arguments: [String]) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let out = Pipe()
                let err = Pipe()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = arguments
                process.standardOutput = out
                process.standardError = err
                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }
                // Both pipes must be drained while the process runs, or it can block.
                var errData = Data()
                let group = DispatchGroup()
                DispatchQueue.global().async(group: group) {
                    errData = err.fileHandleForReading.readDataToEndOfFile()
                }
                let outData = out.fileHandleForReading.readDataToEndOfFile()
                group.wait()
                process.waitUntilExit()

                if process.terminationStatus == 0 {
                    continuation.resume(returning: outData)
                } else {
                    let text = String(decoding: errData.isEmpty ? outData : errData, as: UTF8.self)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(throwing: KreenError(message: text.isEmpty ? tr("The command failed.", "O comando falhou.", "El comando falló.") : text))
                }
            }
        }
    }

    /// Runs a program as if in a terminal, handing over its output as it arrives.
    /// Cancelling the task stops the program.
    static func runInTerminal(_ executable: String, _ arguments: [String],
                              onOutput: @escaping @Sendable (String) -> Void) async throws {
        let running = Cancellable()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                DispatchQueue.global(qos: .userInitiated).async {
                    let process = running.process
                    let out = Pipe()
                    // `script` gives the program a pseudo-terminal and returns its exit code.
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/script")
                    process.arguments = ["-q", "/dev/null", executable] + arguments
                    process.environment = ProcessInfo.processInfo.environment.merging(["TERM": "xterm"]) { $1 }
                    process.standardInput = FileHandle.nullDevice
                    process.standardOutput = out
                    process.standardError = out
                    do {
                        try running.start()
                    } catch {
                        continuation.resume(throwing: error)
                        return
                    }
                    // Only the end is kept, which is where an error message is.
                    var tail = ""
                    while case let data = out.fileHandleForReading.availableData, !data.isEmpty {
                        let text = String(decoding: data, as: UTF8.self)
                        tail = String((tail + text).suffix(2000))
                        onOutput(text)
                    }
                    process.waitUntilExit()

                    if running.isCancelled {
                        continuation.resume(throwing: CancellationError())
                    } else if process.terminationStatus == 0 {
                        continuation.resume()
                    } else {
                        let message = tail.split(whereSeparator: \.isNewline)
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .last { $0.contains("adb:") || $0.contains("error") || $0.contains("Failure") }
                        continuation.resume(throwing: KreenError(message: message ?? tr("The command failed.", "O comando falhou.", "El comando falló.")))
                    }
                }
            }
        } onCancel: {
            running.cancel()
        }
    }
}

/// A process that can be told to stop from another thread, even before it has started.
private final class Cancellable: @unchecked Sendable {
    let process = Process()
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool { lock.withLock { cancelled } }

    func start() throws {
        try lock.withLock {
            if cancelled { throw CancellationError() }
            try process.run()
        }
    }

    func cancel() {
        lock.withLock {
            cancelled = true
            if process.isRunning { process.terminate() }
        }
    }
}
